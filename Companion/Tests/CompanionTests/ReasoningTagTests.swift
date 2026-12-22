import XCTest
@testable import Companion

// Text that mentions reasoning tags is the user's writing, not leaked reasoning.
final class ReasoningTagTests: XCTestCase {
    func testAnswersThatMentionTagsSurviveACloudRewrite() async throws {
        let answers = [
            "Wrap your notes in <thinking> tags, then answer.\n\nSecond paragraph.",
            "Close it with </think> before the answer.\n\nSecond paragraph.",
            "<reasoning> opens the block and </reasoning> closes it.",
        ]
        for answer in answers {
            // The tag came from the selection, escaped inside the request payload.
            let edited = try await rewrite(selection: answer, instruction: "fix grammar", answer: answer)
            XCTAssertEqual(edited, answer)
            let requested = try await rewrite(selection: "", instruction: "write this: \(answer)", answer: answer)
            XCTAssertEqual(requested, answer)
        }
    }

    func testAnswersThatMentionTagsUnpromptedSurviveACloudRewrite() async throws {
        for answer in [
            "Wrap your notes in <thinking> tags, then answer.",
            "Close it with </think> before the answer.",
            "Use <think>a short plan</think> before answering.",
            "<thinking> is the tag to use.",
        ] {
            let result = try await rewrite(selection: "", instruction: "explain prompt tags", answer: answer)
            XCTAssertEqual(result, answer)
        }
    }

    func testLeadingReasoningIsStillRemovedFromACloudRewrite() async throws {
        let plain = try await rewrite(selection: "Fixd.", instruction: "fix", answer: "\n<think>plan</think>\n\nFixed.")
        XCTAssertEqual(plain, "Fixed.")
        // Editing text about one tag doesn't let another tag's reasoning through.
        let other = try await rewrite(selection: "Use <thinking> tag.", instruction: "fix",
            answer: "<think>plan</think>Use the <thinking> tag.")
        XCTAssertEqual(other, "Use the <thinking> tag.")
    }

    // Sends a real request through a stub that answers with the given text.
    private func rewrite(selection: String, instruction: String, answer: String) async throws -> String {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [AnswerStub.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        AnswerStub.answer = answer
        let prompt = try RewriteDispatcher.customPrompt(text: selection, instruction: instruction)
        return try await OpenAICompatibleAPI(session: session).rewrite(
            prompt.userText, systemPrompt: prompt.systemPrompt, providerName: "Test",
            endpoint: URL(string: "https://provider.example/v1/chat/completions")!,
            apiKey: "test-only", authorizationHeader: "Bearer test-only", model: "test")
    }
}

private final class AnswerStub: URLProtocol {
    static var answer = ""
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let body: [String: Any] = ["choices": [["finish_reason": "stop", "message": ["content": Self.answer]]]]
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: body))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
