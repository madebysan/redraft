import Foundation

// URLSession keeps whole requests, including API keys and selected text, in an unencrypted file
// under ~/Library/Caches unless the server forbids it. Redraft never needs a cached answer.
enum NetworkCache {
    // Call before any request starts. Also erases what earlier versions left behind.
    static func disable(_ cache: URLCache = .shared, folder: URL? = defaultFolder) {
        cache.removeAllCachedResponses()
        cache.memoryCapacity = 0
        cache.diskCapacity = 0
        // Larger answers are kept as separate files, which a cache with no capacity never cleans up.
        if let folder { try? FileManager.default.removeItem(at: folder.appendingPathComponent("fsCachedData")) }
    }

    private static var defaultFolder: URL? {
        guard let bundleID = Bundle.main.bundleIdentifier else { return nil }
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent(bundleID)
    }
}
