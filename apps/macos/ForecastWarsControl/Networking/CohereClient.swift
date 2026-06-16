import Foundation

// MARK: - Cohere Client

class CohereClient: AIProviderProtocol {
    let name = "Cohere"
    let defaultModel = "command-r-plus"
    let costPerToken = 0.0000015 // $1.50 per 1M tokens input
    
    private let apiKey: String
    private let baseURL = "https://api.cohere.com/v1"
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
        
        guard let url = URL(string: "\(baseURL)/chat") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody = CohereRequest(
            model: modelName,
            message: prompt,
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
        
        guard let result = try? decoder.decode(CohereResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        let output = result.text
        let inputTokens = result.meta?.tokens?.inputTokens ?? prompt.count / 4
        let outputTokens = result.meta?.tokens?.outputTokens ?? output.count / 4
        
        // Calculate cost
        let inputCost = Double(inputTokens) * 0.0000015
        let outputCost = Double(outputTokens) * 0.000002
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

// MARK: - Cohere Request/Response Models

struct CohereRequest: Codable {
    let model: String
    let message: String
    let temperature: Double
    let maxTokens: Int
}

struct CohereResponse: Codable {
    let text: String
    let meta: CohereMeta?
}

struct CohereMeta: Codable {
    let tokens: CohereTokens?
}

struct CohereTokens: Codable {
    let inputTokens: Int
    let outputTokens: Int
}
