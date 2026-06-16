import Foundation

// MARK: - OpenAI Client

class OpenAIClient: AIProviderProtocol {
    let name = "OpenAI"
    let defaultModel = "gpt-4o"
    let costPerToken = 0.00003 // $0.03 per 1K tokens input
    
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1"
    private var _isAvailable = false
    
    var isAvailable: Bool {
        return !apiKey.isEmpty && apiKey.hasPrefix("sk-")
    }
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func checkAvailability() async -> Bool {
        guard isAvailable else { return false }
        
        // Try a simple models list request
        do {
            _ = try await listModels()
            _isAvailable = true
            return true
        } catch {
            _isAvailable = false
            return false
        }
    }
    
    func generate(prompt: String, model: String?, temperature: Double, maxTokens: Int) async throws -> AIProviderResult {
        let modelName = model ?? defaultModel
        
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody = OpenAIChatRequest(
            model: modelName,
            messages: [
                OpenAIChatMessage(role: "user", content: prompt)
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
        
        guard let result = try? decoder.decode(OpenAIChatResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        guard let choice = result.choices.first else {
            throw AIProviderError.invalidResponse
        }
        
        let output = choice.message.content
        let inputTokens = result.usage?.promptTokens ?? prompt.count / 4
        let outputTokens = result.usage?.completionTokens ?? output.count / 4
        
        // Calculate cost
        let inputCost = Double(inputTokens) * 0.000005 // $5 per 1M tokens
        let outputCost = Double(outputTokens) * 0.000015 // $15 per 1M tokens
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
    
    // MARK: - List Models
    
    func listModels() async throws -> [String] {
        guard let url = URL(string: "\(baseURL)/models") else {
            throw AIProviderError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AIProviderError.apiError("Failed to fetch models")
        }
        
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        
        guard let result = try? decoder.decode(OpenAIModelsResponse.self, from: data) else {
            return []
        }
        
        return result.data.map { $0.id }.sorted()
    }
}

// MARK: - OpenAI Request/Response Models

struct OpenAIChatRequest: Codable {
    let model: String
    let messages: [OpenAIChatMessage]
    let temperature: Double
    let maxTokens: Int
}

struct OpenAIChatMessage: Codable {
    let role: String
    let content: String
}

struct OpenAIChatResponse: Codable {
    let id: String
    let model: String
    let choices: [OpenAIChatChoice]
    let usage: OpenAIUsage?
}

struct OpenAIChatChoice: Codable {
    let index: Int
    let message: OpenAIChatMessage
    let finishReason: String?
}

struct OpenAIUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
}

struct OpenAIModelsResponse: Codable {
    let data: [OpenAIModel]
}

struct OpenAIModel: Codable {
    let id: String
    let object: String
    let created: Int
    let ownedBy: String
}
