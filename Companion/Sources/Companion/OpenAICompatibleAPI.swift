import Foundation

// Shared client for providers that expose an OpenAI-compatible chat completions API.
final class OpenAICompatibleAPI {
    static let shared = OpenAICompatibleAPI()
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    enum APIError: Error, LocalizedError {
        case noAPIKey(String)
        case noModelConfigured(String)
        case requestFailed(String, String)
        case invalidResponse(String)
        case emptyResponse(String)

        var errorDescription: String? {
            switch self {
            case .noAPIKey(let provider):
                return "No \(provider) API key configured. Add one in Settings."
            case .noModelConfigured(let provider):
                return "No \(provider) model configured. Add one in Settings."
            case .requestFailed(let provider, let message):
                return "\(provider) request failed: \(message)"
            case .invalidResponse(let provider):
                return "Invalid response from \(provider)"
            case .emptyResponse(let provider):
                return "Empty response from \(provider)"
            }
        }
    }

    func rewrite(
        _ text: String,
        systemPrompt: String,
        providerName: String,
        endpoint: URL,
        apiKey: String,
        authorizationHeader: String,
        model: String,
        images: [PromptImageAttachment] = [],
        instructionRole: String = "system",
        includeTemperature: Bool = true,
        maxTokensParameter: String? = "max_tokens",
        disableReasoning: Bool = false,
        reasoningEffort: String? = nil,
        providerPreferences: [String: Any]? = nil
    ) async throws -> String {
        try await complete(text, systemPrompt: systemPrompt, providerName: providerName, endpoint: endpoint,
            apiKey: apiKey, authorizationHeader: authorizationHeader, model: model, images: images,
            instructionRole: instructionRole, includeTemperature: includeTemperature,
            maxTokensParameter: maxTokensParameter, disableReasoning: disableReasoning,
            reasoningEffort: reasoningEffort, providerPreferences: providerPreferences).text
    }

    func complete(
        _ text: String, systemPrompt: String, providerName: String, endpoint: URL,
        apiKey: String, authorizationHeader: String, model: String,
        images: [PromptImageAttachment] = [], instructionRole: String = "system",
        includeTemperature: Bool = true, maxTokensParameter: String? = "max_tokens",
        disableReasoning: Bool = false, reasoningEffort: String? = nil,
        providerPreferences: [String: Any]? = nil, webSearch: Bool = false
    ) async throws -> TextCompletion {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedKey.isEmpty else { throw APIError.noAPIKey(providerName) }
        guard !trimmedModel.isEmpty else { throw APIError.noModelConfigured(providerName) }

        var body: [String: Any] = [
            "model": trimmedModel,
            "messages": [
                ["role": instructionRole, "content": systemPrompt],
                ["role": "user", "content": userContent(text: text, images: images)]
            ]
        ]
        if includeTemperature {
            body["temperature"] = 0.3
        }
        if let reasoningEffort {
            body["reasoning"] = ["effort": reasoningEffort, "exclude": true]
        } else if disableReasoning {
            body["reasoning"] = ["enabled": false]
        }
        if let providerPreferences { body["provider"] = providerPreferences }
        if webSearch { body["plugins"] = [WebSearch.plugin] }
        if let maxTokensParameter {
            body[maxTokensParameter] = 4096
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(authorizationHeader, forHTTPHeaderField: "authorization")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 60

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse(providerName)
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = errorMessage(from: data)
            throw APIError.requestFailed(providerName, "HTTP \(httpResponse.statusCode): \(errorBody)")
        }

        return try webSearch ? WebSearch.completion(from: data, request: text)
            : TextCompletion(text: CompletionValidator.openAI(data, request: text))
    }

    private func userContent(text: String, images: [PromptImageAttachment]) -> Any {
        guard !images.isEmpty else { return text }

        var content: [[String: Any]] = [
            ["type": "text", "text": text]
        ]

        for image in images {
            let encoded = image.data.base64EncodedString()
            let dataURL = "data:\(image.mimeType);base64,\(encoded)"
            content.append([
                "type": "image_url",
                "image_url": ["url": dataURL]
            ])
        }

        return content
    }

    private func errorMessage(from data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                return message.truncatedForDisplay()
            }

            if let message = json["message"] as? String {
                return message.truncatedForDisplay()
            }
        }

        let raw = String(data: data, encoding: .utf8) ?? "Unknown error"
        return raw.truncatedForDisplay()
    }

}

private extension String {
    func truncatedForDisplay(limit: Int = 220) -> String {
        guard count > limit else { return self }
        return "\(prefix(limit))..."
    }
}
