import Foundation

struct OllamaGenerateRequest: Codable {
    let model: String
    let prompt: String
    let stream: Bool
    let options: OllamaOptions?
    
    init(model: String, prompt: String, stream: Bool = false, options: OllamaOptions? = nil) {
        self.model = model
        self.prompt = prompt
        self.stream = stream
        self.options = options
    }
}

struct OllamaOptions: Codable {
    let temperature: Double?
    let topP: Double?
    let maxTokens: Int?
    
    enum CodingKeys: String, CodingKey {
        case temperature
        case topP = "top_p"
        case maxTokens = "num_predict"
    }
}

struct OllamaGenerateResponse: Codable {
    let model: String
    let response: String
    let done: Bool
    let totalDuration: Int64?
    let loadDuration: Int64?
    let promptEvalCount: Int?
    let evalCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case model
        case response
        case done
        case totalDuration = "total_duration"
        case loadDuration = "load_duration"
        case promptEvalCount = "prompt_eval_count"
        case evalCount = "eval_count"
    }
}

struct OllamaModelInfo: Codable {
    let name: String
    let modifiedAt: String
    let size: Int64
    
    enum CodingKeys: String, CodingKey {
        case name
        case modifiedAt = "modified_at"
        case size
    }
}

struct OllamaModelListResponse: Codable {
    let models: [OllamaModelInfo]
}

class OllamaClient {
    private let baseURL: String
    
    init(baseURL: String = "http://127.0.0.1:11434") {
        self.baseURL = baseURL
    }
    
    func isAvailable() async -> Bool {
        guard let url = URL(string: "\(baseURL)/api/tags") else {
            return false
        }
        
        do {
            let (_, response) = try await URLSession.shared.data(from: url)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }
    
    func listModels() async throws -> [OllamaModelInfo] {
        guard let url = URL(string: "\(baseURL)/api/tags") else {
            throw OllamaError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw OllamaError.requestFailed
        }
        
        let result = try JSONDecoder().decode(OllamaModelListResponse.self, from: data)
        return result.models
    }
    
    func generate(model: String, prompt: String, temperature: Double = 0.7) async throws -> OllamaGenerationResult {
        guard let url = URL(string: "\(baseURL)/api/generate") else {
            throw OllamaError.invalidURL
        }
        
        let requestBody = OllamaGenerateRequest(
            model: model,
            prompt: prompt,
            stream: false,
            options: OllamaOptions(
                temperature: temperature,
                topP: 0.9,
                maxTokens: 2048
            )
        )
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw OllamaError.generationFailed
        }
        
        let result = try JSONDecoder().decode(OllamaGenerateResponse.self, from: data)
        
        return OllamaGenerationResult(
            output: result.response,
            inputTokens: result.promptEvalCount ?? prompt.count / 4,
            outputTokens: result.evalCount ?? result.response.count / 4,
            model: result.model
        )
    }
    
    func generateStreaming(model: String, prompt: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let url = URL(string: "\(baseURL)/api/generate") else {
                        throw OllamaError.invalidURL
                    }
                    
                    let requestBody = OllamaGenerateRequest(
                        model: model,
                        prompt: prompt,
                        stream: true
                    )
                    
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.httpBody = try JSONEncoder().encode(requestBody)
                    
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    
                    guard let httpResponse = response as? HTTPURLResponse,
                          httpResponse.statusCode == 200 else {
                        throw OllamaError.generationFailed
                    }
                    
                    var buffer = Data()
                    for try await byte in bytes {
                        buffer.append(byte)
                        
                        // Process line by line for NDJSON
                        if byte == 10 { // newline
                            if let line = String(data: buffer, encoding: .utf8),
                               let data = line.data(using: .utf8),
                               let chunk = try? JSONDecoder().decode(OllamaGenerateResponse.self, from: data) {
                                continuation.yield(chunk.response)
                                
                                if chunk.done {
                                    continuation.finish()
                                    return
                                }
                            }
                            buffer = Data()
                        }
                    }
                    
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}

struct OllamaGenerationResult {
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let model: String
}

enum OllamaError: Error {
    case invalidURL
    case requestFailed
    case generationFailed
    case decodingFailed
}
