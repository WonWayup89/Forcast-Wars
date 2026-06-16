import Foundation

struct OpenAIChatRequest: Codable {
    let model: String
    let messages: [OpenAIMessage]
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

struct OpenAIMessage: Codable {
    let role: String
    let content: String
}

struct OpenAIChatResponse: Codable {
    let id: String
    let choices: [OpenAIChoice]
    let usage: OpenAIUsage?
}

struct OpenAIChoice: Codable {
    let message: OpenAIMessage
    let finishReason: String?
    
    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
}

struct OpenAIUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }
}

struct OpenAIModelInfo: Codable {
    let id: String
    let object: String
    let created: Int
    let ownedBy: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case object
        case created
        case ownedBy = "owned_by"
    }
}

struct OpenAIModelListResponse: Codable {
    let data: [OpenAIModelInfo]
}

class OpenAIClient {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1"
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func isAvailable() async -> Bool {
        guard !apiKey.isEmpty else {
            return false
        }
        
        do {
            _ = try await listModels()
            return true
        } catch {
            return false
        }
    }
    
    func listModels() async throws -> [OpenAIModelInfo] {
        guard let url = URL(string: "\(baseURL)/models") else {
            throw OpenAIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw OpenAIError.requestFailed
        }
        
        let result = try JSONDecoder().decode(OpenAIModelListResponse.self, from: data)
        return result.data
    }
    
    func generate(model: String, prompt: String, temperature: Double = 0.7) async throws -> OpenAIGenerationResult {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw OpenAIError.invalidURL
        }
        
        let requestBody = OpenAIChatRequest(
            model: model,
            messages: [
                OpenAIMessage(role: "system", content: "You are a debate agent participating in a forecast prediction debate. Be concise, persuasive, and provide evidence-based arguments."),
                OpenAIMessage(role: "user", content: prompt)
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
            if let errorData = String(data: data, encoding: .utf8) {
                print("OpenAI Error: \(errorData)")
            }
            throw OpenAIError.generationFailed
        }
        
        let result = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        
        guard let choice = result.choices.first else {
            throw OpenAIError.noResponse
        }
        
        return OpenAIGenerationResult(
            output: choice.message.content,
            inputTokens: result.usage?.promptTokens ?? prompt.count / 4,
            outputTokens: result.usage?.completionTokens ?? choice.message.content.count / 4,
            model: model
        )
    }
    
    func generateStreaming(model: String, prompt: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let url = URL(string: "\(baseURL)/chat/completions") else {
                        throw OpenAIError.invalidURL
                    }
                    
                    let requestBody = OpenAIChatRequest(
                        model: model,
                        messages: [
                            OpenAIMessage(role: "system", content: "You are a debate agent participating in a forecast prediction debate."),
                            OpenAIMessage(role: "user", content: prompt)
                        ],
                        temperature: 0.7,
                        maxTokens: 2048,
                        topP: 0.9
                    )
                    
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                    request.httpBody = try JSONEncoder().encode(requestBody)
                    
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    
                    guard let httpResponse = response as? HTTPURLResponse,
                          httpResponse.statusCode == 200 else {
                        throw OpenAIError.generationFailed
                    }
                    
                    // For simplicity, accumulate and return (streaming implementation would parse SSE)
                    var buffer = Data()
                    for try await byte in bytes {
                        buffer.append(byte)
                    }
                    
                    if let result = try? JSONDecoder().decode(OpenAIChatResponse.self, from: buffer),
                       let choice = result.choices.first {
                        continuation.yield(choice.message.content)
                    }
                    
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}

struct OpenAIGenerationResult {
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let model: String
}

enum OpenAIError: Error {
    case invalidURL
    case requestFailed
    case generationFailed
    case decodingFailed
    case noResponse
    case invalidAPIKey
}
