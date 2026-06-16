import Foundation

// MARK: - Mistral Client

class MistralClient: AIProviderProtocol {
    let name = "Mistral"
    let defaultModel = "mistral-large-latest"
    let costPerToken = 0.000002 // $2 per 1M tokens input
    
    private let apiKey: String
    private let baseURL = "https://api.mistral.ai/v1"
    private var _isAvailable = false
    
    var isAvailable: Bool {
        return !apiKey.isEmpty
    }
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func checkAvailability() async -> Bool {
        guard isAvailable else { return false }
        _isAvailable = true
        return true
    }
    
    func generate(prompt: String, model: String?, temperature: Double, maxTokens: Int) async throws -> AIProviderResult {
        let modelName = model ?? defaultModel
        
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody = MistralRequest(
            model: modelName,
            messages: [
                MistralMessage(role: "user", content: prompt)
            ],
            temperature: temperature,
            maxTokens: maxTokens
        )
        
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let jsonData = try encoder.encode(requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60
        
        let startTime = Date()
        let (data, response) = try await URLSession.shared.data(for: request)
        let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)
        
        if let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 429 {
                throw AIProviderError.rateLimited
            }
            guard httpResponse.statusCode == 200 else {
                throw AIProviderError.apiError("HTTP \(httpResponse.statusCode)")
            }
        }
        
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        
        guard let result = try? decoder.decode(MistralResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        guard let choice = result.choices.first else {
            throw AIProviderError.invalidResponse
        }
        
        let output = choice.message.content
        let inputTokens = result.usage?.promptTokens ?? prompt.count / 4
        let outputTokens = result.usage?.completionTokens ?? output.count / 4
        
        // Calculate cost
        let inputCost = Double(inputTokens) * 0.000002
        let outputCost = Double(outputTokens) * 0.000006
        let costUsd = inputCost + outputCost
        
        return AIProviderResult(
            output: output,
            model: result.model,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            latencyMs: latencyMs,
            costUsd: costUsd
        )
    }
}

// MARK: - Mistral Request/Response Models

struct MistralRequest: Codable {
    let model: String
    let messages: [MistralMessage]
    let temperature: Double
    let maxTokens: Int
}

struct MistralMessage: Codable {
    let role: String
    let content: String
}

struct MistralResponse: Codable {
    let id: String
    let model: String
    let choices: [MistralChoice]
    let usage: MistralUsage?
}

struct MistralChoice: Codable {
    let index: Int
    let message: MistralMessage
    let finishReason: String?
}

struct MistralUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
}
