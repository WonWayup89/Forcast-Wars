import Foundation

private struct LegacyOllamaGenerateRequest: Encodable {
    let model: String
    let prompt: String
    let stream: Bool
    let options: LegacyOllamaOptions
}

private struct LegacyOllamaOptions: Encodable {
    let temperature: Double
    let topP: Double
    let maxTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case temperature
        case topP = "top_p"
        case maxTokens = "num_predict"
    }
}

private struct LegacyOllamaGenerateResponse: Decodable {
    let model: String
    let response: String
    let promptEvalCount: Int?
    let evalCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case model
        case response
        case promptEvalCount = "prompt_eval_count"
        case evalCount = "eval_count"
    }
}

class LegacyOllamaClient {
    private let baseURL: String
    
    init(baseURL: String = "http://127.0.0.1:11434") {
        self.baseURL = baseURL
    }
    
    func generate(model: String, prompt: String, temperature: Double = 0.7) async throws -> LegacyOllamaGenerationResult {
        guard let url = URL(string: "\(baseURL)/api/generate") else {
            throw LegacyOllamaError.invalidURL
        }
        
        let requestBody = LegacyOllamaGenerateRequest(
            model: model,
            prompt: prompt,
            stream: false,
            options: LegacyOllamaOptions(temperature: temperature, topP: 0.9, maxTokens: 2048)
        )
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw LegacyOllamaError.generationFailed
        }
        
        let result = try JSONDecoder().decode(LegacyOllamaGenerateResponse.self, from: data)
        return LegacyOllamaGenerationResult(
            output: result.response,
            inputTokens: result.promptEvalCount ?? prompt.count / 4,
            outputTokens: result.evalCount ?? result.response.count / 4,
            model: result.model
        )
    }
}

struct LegacyOllamaGenerationResult {
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let model: String
}

enum LegacyOllamaError: Error {
    case invalidURL
    case generationFailed
}
