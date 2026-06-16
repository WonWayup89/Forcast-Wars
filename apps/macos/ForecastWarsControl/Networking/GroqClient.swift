import Foundation

// MARK: - Groq Client

class GroqClient: AIProviderProtocol {
    let name = "Groq"
    let defaultModel = "llama-3.1-70b-versatile"
    let costPerToken = 0.0000005 // $0.59 per 1M tokens (very fast)
    
    private let apiKey: String
    private let baseURL = "https://api.groq.com/openai/v1"
    private var _isAvailable = false
    
    var isAvailable: Bool {
        return !apiKey.isEmpty && apiKey.hasPrefix("gsk_")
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
        
        let requestBody = GroqRequest(
            model: modelName,
            messages: [
                GroqMessage(role: "user", content: prompt)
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
        request.timeoutInterval = 30 // Groq is fast, lower timeout
        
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
        
        guard let result = try? decoder.decode(GroqResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        guard let choice = result.choices.first else {
            throw AIProviderError.invalidResponse
        }
        
        let output = choice.message.content
        let inputTokens = result.usage?.promptTokens ?? prompt.count / 4
        let outputTokens = result.usage?.completionTokens ?? output.count / 4
        
        // Calculate cost (Groq is very cheap)
        let inputCost = Double(inputTokens) * 0.00000059
        let outputCost = Double(outputTokens) * 0.00000079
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

// MARK: - Groq Request/Response Models

struct GroqRequest: Codable {
    let model: String
    let messages: [GroqMessage]
    let temperature: Double
    let maxTokens: Int
}

struct GroqMessage: Codable {
    let role: String
    let content: String
}

struct GroqResponse: Codable {
    let id: String
    let model: String
    let choices: [GroqChoice]
    let usage: GroqUsage?
}

struct GroqChoice: Codable {
    let index: Int
    let message: GroqMessage
    let finishReason: String?
}

struct GroqUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
}
