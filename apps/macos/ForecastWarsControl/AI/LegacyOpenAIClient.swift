import Foundation

private struct LegacyOpenAIChatRequest: Encodable {
    let model: String
    let messages: [LegacyOpenAIMessage]
    let temperature: Double
    let maxTokens: Int
    let topP: Double
    
    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
        case topP = "top_p"
    }
}

private struct LegacyOpenAIMessage: Codable {
    let role: String
    let content: String
}

private struct LegacyOpenAIChatResponse: Decodable {
    let choices: [LegacyOpenAIChoice]
    let usage: LegacyOpenAIUsage?
}

private struct LegacyOpenAIChoice: Decodable {
    let message: LegacyOpenAIMessage
}

private struct LegacyOpenAIUsage: Decodable {
    let promptTokens: Int
    let completionTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
    }
}

class LegacyOpenAIClient {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1"
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func generate(model: String, prompt: String, temperature: Double = 0.7) async throws -> LegacyOpenAIGenerationResult {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw LegacyOpenAIError.invalidURL
        }
        
        let requestBody = LegacyOpenAIChatRequest(
            model: model,
            messages: [
                LegacyOpenAIMessage(role: "system", content: "You are a debate agent participating in a forecast prediction debate. Be concise, persuasive, and provide evidence-based arguments."),
                LegacyOpenAIMessage(role: "user", content: prompt)
            ],
            temperature: temperature,
            maxTokens: 2048,
            topP: 0.9
        )
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw LegacyOpenAIError.generationFailed
        }
        
        let result = try JSONDecoder().decode(LegacyOpenAIChatResponse.self, from: data)
        guard let choice = result.choices.first else {
            throw LegacyOpenAIError.noResponse
        }
        
        return LegacyOpenAIGenerationResult(
            output: choice.message.content,
            inputTokens: result.usage?.promptTokens ?? prompt.count / 4,
            outputTokens: result.usage?.completionTokens ?? choice.message.content.count / 4,
            model: model
        )
    }
}

struct LegacyOpenAIGenerationResult {
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let model: String
}

enum LegacyOpenAIError: Error {
    case invalidURL
    case generationFailed
    case noResponse
}
