import XCTest
@testable import Companion

// Uses a private cache folder and a fake key, never the user's real cache.
final class NetworkCacheTests: XCTestCase {
    private let secrets = ["fake-key-123", "private selection", "private result"]
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("CompanionCache-\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        CacheableResponseStub.padding = 0
        try? FileManager.default.removeItem(at: folder)
    }

    func testRequestsLeaveNothingOnDiskAndEarlierEntriesAreErased() async throws {
        // An install that ran before the fix: the request and answer reach the disk.
        let earlier = makeCache()
        try await send(through: earlier)
        try await waitUntil { self.secretsOnDisk() == self.secrets }
        // A longer answer goes into a file of its own.
        CacheableResponseStub.padding = 30_000
        try await send(through: earlier, path: "long")
        try await waitUntil { !self.separateFiles().isEmpty }

        // The next launch erases them.
        let current = makeCache()
        NetworkCache.disable(current, folder: folder)
        try await waitUntil { self.secretsOnDisk().isEmpty && self.separateFiles().isEmpty }

        // Nothing sent afterwards is written, in memory or on disk.
        try await send(through: current)
        try await Task.sleep(nanoseconds: 1_500_000_000)
        XCTAssertEqual(secretsOnDisk(), [])
        XCTAssertEqual(separateFiles(), [])
        XCTAssertNil(current.cachedResponse(for: request))
        XCTAssertEqual(current.currentMemoryUsage, 0)
    }

    private var request: URLRequest {
        var request = URLRequest(url: URL(string: "https://provider.example/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("Bearer fake-key-123", forHTTPHeaderField: "authorization")
        request.httpBody = Data("private selection".utf8)
        return request
    }

    private func makeCache() -> URLCache {
        URLCache(memoryCapacity: 1 << 20, diskCapacity: 1 << 24, directory: folder)
    }

    private func send(through cache: URLCache, path: String? = nil) async throws {
        let config = URLSessionConfiguration.default
        config.protocolClasses = [CacheableResponseStub.self]
        config.urlCache = cache
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var request = self.request
        if let path { request.url?.appendPathComponent(path) }
        _ = try await session.data(for: request)
    }

    private func separateFiles() -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: folder.appendingPathComponent("fsCachedData").path)) ?? []
    }

    private func secretsOnDisk() -> [String] {
        let files = (FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)?.allObjects as? [URL]) ?? []
        let contents = files.compactMap { try? Data(contentsOf: $0) }
        return secrets.filter { secret in contents.contains { $0.range(of: Data(secret.utf8)) != nil } }
    }

    // URLCache writes and erases in the background.
    private func waitUntil(_ condition: () -> Bool, line: UInt = #line) async throws {
        for _ in 0..<100 {
            if condition() { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTFail("Timed out. On disk: \(secretsOnDisk())", line: line)
    }
}

// A provider that answers without Cache-Control: no-store.
private final class CacheableResponseStub: URLProtocol {
    static var padding = 0
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!, cacheStoragePolicy: .allowed)
        client?.urlProtocol(self, didLoad: Data(("private result" + String(repeating: " ", count: Self.padding)).utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
