import Foundation

enum CompletionError: LocalizedError {
    case incomplete(String)
    case refused
    case invalid
    case empty

    var errorDescription: String? {
        switch self {
        case .incomplete: return "The model stopped before finishing. Your original text is unchanged."
        case .refused: return "The model declined this rewrite. Your original text is unchanged."
        case .invalid: return "The provider returned an unrecognized response. Your original text is unchanged."
        case .empty: return "The model returned no text. Your original text is unchanged."
        }
    }
}

enum CompletionValidator {
    // `request` is the user text that was sent, so tags it mentions aren't mistaken for reasoning.
    static func openAI(_ data: Data, request: String = "", localServer: Bool = false) throws -> String {
        let root = try object(data)
        let body = root["data"] as? [String: Any] ?? root
        guard let choice = (body["choices"] as? [[String: Any]])?.first,
              let message = choice["message"] as? [String: Any] else { throw CompletionError.invalid }
        let finishReason = choice["finish_reason"] as? String
        let text = stripReasoning(message["content"] as? String ?? "", request: request,
            localServer: localServer, truncated: finishReason == "length")
        if let refusal = message["refusal"] as? String, !refusal.isEmpty { throw CompletionError.refused }
        switch finishReason {
        case "stop": return try nonempty(text)
        case "length": throw CompletionError.incomplete(text)
        case "content_filter": throw CompletionError.refused
        // Some local servers omit finish_reason on a normal completion.
        case nil, "": return try nonempty(text)
        default: throw CompletionError.invalid
        }
    }

    // Thinking models (Qwen, DeepSeek R1, LFM) can leak their reasoning ahead of the answer as
    // <think>…</think>. Pasting that into the user's document is never wanted. Tags anywhere else,
    // or tags the request itself mentions, are the user's text and stay.
    private static func stripReasoning(_ text: String, request: String, localServer: Bool, truncated: Bool) -> String {
        // "/think>" also matches the closing tag inside a JSON payload, where it reads <\/think>.
        let tags = ["think", "thinking", "reasoning"].filter {
            !request.contains("<\($0)>") && !request.contains("/\($0)>")
        }
        var output = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while let tag = tags.first(where: { output.hasPrefix("<\($0)>") }) {
            guard let end = output.range(of: "</\(tag)>") else {
                // Cut off while still thinking: there is no answer. Otherwise it is ordinary text.
                return localServer || truncated ? "" : output
            }
            output = output[end.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard localServer else { return output }
        // Some local chat templates open the tag themselves, so only the closing one shows up.
        for tag in tags {
            if let end = output.range(of: "</\(tag)>"), !output[..<end.lowerBound].contains("<\(tag)>") {
                return output[end.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return output
    }

    static func anthropic(_ data: Data) throws -> String {
        let body = try object(data)
        guard let content = body["content"] as? [[String: Any]] else { throw CompletionError.invalid }
        let text = content.filter { $0["type"] as? String == "text" }
            .compactMap { $0["text"] as? String }.joined(separator: "\n")
        switch body["stop_reason"] as? String {
        case "end_turn", "stop_sequence": return try nonempty(text)
        case "max_tokens": throw CompletionError.incomplete(text)
        case "refusal": throw CompletionError.refused
        default: throw CompletionError.invalid
        }
    }

    private static func object(_ data: Data) throws -> [String: Any] {
        guard let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CompletionError.invalid
        }
        return value
    }

    private static func nonempty(_ text: String) throws -> String {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw CompletionError.empty }
        return cleaned
    }
}
