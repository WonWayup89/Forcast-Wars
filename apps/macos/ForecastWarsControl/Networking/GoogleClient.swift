import Foundation

// MARK: - Google (Gemini) Client

class GoogleClient: AIProviderProtocol {
    let name = "Google"
    let defaultModel = "gemini-1.5-flash"
    let costPerToken = 0.00000125 // $1.25 per 1M tokens input
    
    private let apiKey: String
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta"
    private var _isAvailable = false
    
    var isAvailable: Bool {
        return !apiKey.isEmpty && apiKey.hasPrefix("AIza")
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
        
        guard let url = URL(string: "\(baseURL)/models/\(modelName):generateContent?key=\(apiKey)") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody = GeminiRequest(
            contents: [
                GeminiContent(
                    parts: [
                        GeminiPart(text: prompt)
                    ]
                )
            ],
            generationConfig: GeminiGenerationConfig(
                temperature: temperature,
                maxOutputTokens: maxTokens
            )
        )
        
        let encoder = JSONEncoder()
        let jsonData = try encoder.encode(requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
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
        
        guard let result = try? decoder.decode(GeminiResponse.self, from: data) else {
            throw AIProviderError.invalidResponse
        }
        
        let output = result.candidates.first?.content.parts.first?.text ?? ""
        let inputTokens = result.usageMetadata?.promptTokenCount ?? prompt.count / 4
        let outputTokens = result.usageMetadata?.candidatesTokenCount ?? output.count / 4
        
        // Calculate cost
        let inputCost = Double(inputTokens) * 0.00000035 // Flash is very cheap
        let outputCost = Double(outputTokens) * 0.00000105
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

// MARK: - Gemini Request/Response Models

struct GeminiRequest: Codable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig
}

struct GeminiContent: Codable {
    let parts: [GeminiPart]
}

struct GeminiPart: Codable {
    let text: String
}

struct GeminiGenerationConfig: Codable {
    let temperature: Double
    let maxOutputTokens: Int
}

struct GeminiResponse: Codable {
    let candidates: [GeminiCandidate]
    let usageMetadata: GeminiUsageMetadata?
}

struct GeminiCandidate: Codable {
    let content: GeminiContent
    let finishReason: String?
}

struct GeminiUsageMetadata: Codable {
    let promptTokenCount: Int
    let candidatesTokenCount: Int
    let totalTokenCount: Int
}
