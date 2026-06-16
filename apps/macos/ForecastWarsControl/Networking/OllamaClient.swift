import Foundation

// MARK: - Ollama Client

class OllamaClient: AIProviderProtocol {
    let name = "Ollama"
    let defaultModel = "llama3.1:8b"
    let costPerToken = 0.0
    
    private let baseURL: String
    private var _isAvailable = false
    private var lastCheck = Date.distantPast
    
    var isAvailable: Bool {
        // Refresh availability every 30 seconds
        if Date().timeIntervalSince(lastCheck) > 30 {
            Task {
                _ = await checkAvailability()
            }
        }
        return _isAvailable
    }
    
    init(baseURL: String = "http://127.0.0.1:11434") {
        self.baseURL = baseURL
    }
    
    func checkAvailability() async -> Bool {
        guard let url = URL(string: "\(baseURL)/api/tags") else {
            _isAvailable = false
            return false
        }
        
        do {
            let (_, response) = try await URLSession.shared.data(from: url)
            _isAvailable = (response as? HTTPURLResponse)?.statusCode == 200
            lastCheck = Date()
            return _isAvailable
        } catch {
            _isAvailable = false
            lastCheck = Date()
            return false
        }
    }
    
    func generate(prompt: String, model: String?, temperature: Double, maxTokens: Int) async throws -> AIProviderResult {
        let modelName = model ?? defaultModel
        
        guard let url = URL(string: "\(baseURL)/api/generate") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody: [String: Any] = [
            "model": modelName,
            "prompt": prompt,
            "stream": false,
            "options": [
                "temperature": temperature,
                "num_predict": maxTokens
            ]
        ]
        
        let jsonData = try JSONSerialization.data(withJSONObject: requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        
        let startTime = Date()
        let (data, response) = try await URLSession.shared.data(for: request)
        let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)
        
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AIProviderError.apiError("Ollama returned error")
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let output = json["response"] as? String else {
            throw AIProviderError.invalidResponse
        }
        
        // Estimate tokens (Ollama doesn't always return token counts)
        let inputTokens = prompt.count / 4
        let outputTokens = output.count / 4
        
        return AIProviderResult(
            output: output,
            model: modelName,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            latencyMs: latencyMs,
            costUsd: 0.0
        )
    }
    
    // MARK: - List Models
    
    func listModels() async throws -> [OllamaModel] {
        guard let url = URL(string: "\(baseURL)/api/tags") else {
            throw AIProviderError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AIProviderError.apiError("Failed to fetch models")
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = json["models"] as? [[String: Any]] else {
            return []
        }
        
        return models.compactMap { modelData in
            guard let name = modelData["name"] as? String else { return nil }
            return OllamaModel(
                name: name,
                size: modelData["size"] as? Int64,
                parameterSize: modelData["details"] as? [String: Any] ?? [:]
            )
        }
    }
    
    // MARK: - Pull Model
    
    func pullModel(_ modelName: String) async throws {
        guard let url = URL(string: "\(baseURL)/api/pull") else {
            throw AIProviderError.invalidURL
        }
        
        let requestBody: [String: Any] = [
            "name": modelName,
            "stream": false
        ]
        
        let jsonData = try JSONSerialization.data(withJSONObject: requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 300 // 5 minutes for pulling
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AIProviderError.apiError("Failed to pull model")
        }
    }
}

// MARK: - Ollama Model

struct OllamaModel {
    let name: String
    let size: Int64?
    let parameterSize: [String: Any]
    
    var displayName: String {
        name.components(separatedBy: ":").first?.replacingOccurrences(of: "-", with: " ").capitalized ?? name
    }
    
    var parameterCount: String {
        parameterSize["parameter_size"] as? String ?? "Unknown"
    }
}

// MARK: - AI Provider Errors

enum AIProviderError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case apiError(String)
    case rateLimited
    case insufficientCredits
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from API"
        case .apiError(let message):
            return "API Error: \(message)"
        case .rateLimited:
            return "Rate limited - too many requests"
        case .insufficientCredits:
            return "Insufficient API credits"
        }
    }
}
