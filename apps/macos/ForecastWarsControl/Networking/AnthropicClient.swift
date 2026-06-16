import Foundation

// MARK: - Anthropic Client

class AnthropicClient: AIProviderProtocol {
    let name = "Anthropic"
    let defaultModel = "claude-3-sonnet-20240229"
    let costPerToken = 0.000008 // $8 per 1M tokens input
    
    private let apiKey: String
    private let baseURL = "https://api.anthropic.com/v1"
    private var _isAvailable = false
    
    var isAvailable: Bool {
        return !apiKey.isEmpty && apiKey.hasPrefix("sk-ant-")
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
        
        guard let url = URL(string: "\(baseURL)/messages") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody = AnthropicRequest(
            model: modelName,
            maxTokens: maxTokens,
            temperature: temperature,
            messages: [
                AnthropicMessage(role: "user", content: prompt)
            ]
        )
        
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let jsonData = try encoder.encode(requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("\(apiKey)", forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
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
        
        guard let result = try? decoder.decode(AnthropicResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        let output = result.content.first?.text ?? ""
        let inputTokens = result.usage.inputTokens
        let outputTokens = result.usage.outputTokens
        
        // Calculate cost (Claude 3 Sonnet: $3/M input, $15/M output)
        let inputCost = Double(inputTokens) * 0.000003
        let outputCost = Double(outputTokens) * 0.000015
        let costUsd = inputCost + outputCost
        
        return AIProviderResult(
            output: output,
            model: modelName,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            latencyMs: latencyMs,
            costUsd: costUsd
        )
    }
}

// MARK: - Anthropic Request/Response Models

struct AnthropicRequest: Codable {
    let model: String
    let maxTokens: Int
    let temperature: Double
    let messages: [AnthropicMessage]
}

struct AnthropicMessage: Codable {
    let role: String
    let content: String
}

struct AnthropicResponse: Codable {
    let id: String
    let model: String
    let content: [AnthropicContent]
    let usage: AnthropicUsage
}

struct AnthropicContent: Codable {
    let type: String
    let text: String
}

struct AnthropicUsage: Codable {
    let inputTokens: Int
    let outputTokens: Int
}
