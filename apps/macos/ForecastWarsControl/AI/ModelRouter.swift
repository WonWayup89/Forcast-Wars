import Foundation

enum ModelTaskClass: String {
    case debateOpening = "debate_opening"
    case debateRebuttal = "debate_rebuttal"
    case debateClosing = "debate_closing"
    case debateFactCheck = "debate_fact_check"
    case debateJudge = "debate_judge"
    case debateNarrate = "debate_narrate"
}

enum AiProvider: String {
    case appleFoundation = "apple_foundation"
    case localFree = "local_free"
    case paidCloud = "paid_cloud"
    case mock = "mock"
}

enum AiStackLayer: String {
    case appleOnDevice = "apple_on_device"
    case localOllama = "local_ollama"
    case cloudOpenAI = "cloud_openai"
}

struct ModelRouteRequest {
    let taskClass: ModelTaskClass
    let input: String
    let agentRole: String?
    let requiresHighReasoning: Bool
    let privacyMode: Bool
    
    init(
        taskClass: ModelTaskClass,
        input: String,
        agentRole: String? = nil,
        requiresHighReasoning: Bool = false,
        privacyMode: Bool = false
    ) {
        self.taskClass = taskClass
        self.input = input
        self.agentRole = agentRole
        self.requiresHighReasoning = requiresHighReasoning
        self.privacyMode = privacyMode
    }
}

struct ModelRouteSelection {
    let layer: AiStackLayer
    let provider: AiProvider
    let model: String
    let reason: String
    let estimatedCostUsd: Double
    let confidence: Double
    let escalationPath: [String]
}

struct ModelRouteResult {
    let layer: AiStackLayer
    let provider: AiProvider
    let model: String
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let latencyMs: Int
    let escalated: Bool
    let confidence: Double
}

class ModelRouter {
    private var ollamaClient: OllamaClient?
    private var openAIClient: OpenAIClient?
    private var useLocalModels: Bool
    private var useCloudFallback: Bool
    
    init(
        ollamaBaseURL: String = "http://127.0.0.1:11434",
        openAIKey: String = "",
        useLocalModels: Bool = true,
        useCloudFallback: Bool = false
    ) {
        self.useLocalModels = useLocalModels
        self.useCloudFallback = useCloudFallback
        
        if useLocalModels {
            self.ollamaClient = OllamaClient(baseURL: ollamaBaseURL)
        }
        
        if useCloudFallback && !openAIKey.isEmpty {
            self.openAIClient = OpenAIClient(apiKey: openAIKey)
        }
    }
    
    func select(request: ModelRouteRequest) -> ModelRouteSelection {
        return planStackRoute(request)
    }
    
    func run(request: ModelRouteRequest) async -> ModelRouteResult {
        let started = Date()
        var selection = select(request: request)
        var escalated = false
        
        // Try local models first
        if useLocalModels && selection.provider == .localFree {
            if let ollama = ollamaClient {
                do {
                    let result = try await ollama.generate(
                        model: selection.model,
                        prompt: request.input
                    )
                    
                    return ModelRouteResult(
                        layer: selection.layer,
                        provider: selection.provider,
                        model: selection.model,
                        output: result.output,
                        inputTokens: result.inputTokens,
                        outputTokens: result.outputTokens,
                        latencyMs: Int(Date().timeIntervalSince(started) * 1000),
                        escalated: false,
                        confidence: selection.confidence
                    )
                } catch {
                    // Escalate to cloud if local fails
                    if useCloudFallback {
                        escalated = true
                        selection = ModelRouteSelection(
                            layer: .cloudOpenAI,
                            provider: .paidCloud,
                            model: "gpt-4o",
                            reason: "Local model failed, escalating to cloud",
                            estimatedCostUsd: 0.03,
                            confidence: 0.95,
                            escalationPath: [selection.model, "gpt-4o"]
                        )
                    }
                }
            }
        }
        
        // Try cloud fallback
        if useCloudFallback && selection.provider == .paidCloud {
            if let openAI = openAIClient {
                do {
                    let result = try await openAI.generate(
                        model: selection.model,
                        prompt: request.input
                    )
                    
                    return ModelRouteResult(
                        layer: selection.layer,
                        provider: selection.provider,
                        model: selection.model,
                        output: result.output,
                        inputTokens: result.inputTokens,
                        outputTokens: result.outputTokens,
                        latencyMs: Int(Date().timeIntervalSince(started) * 1000),
                        escalated: escalated,
                        confidence: selection.confidence
                    )
                } catch {
                    // Fall back to mock
                }
            }
        }
        
        // Mock fallback
        let output = mockOutput(request: request, selection: selection)
        return ModelRouteResult(
            layer: selection.layer,
            provider: .mock,
            model: "mock",
            output: output,
            inputTokens: request.input.count / 4,
            outputTokens: output.count / 4,
            latencyMs: Int(Date().timeIntervalSince(started) * 1000),
            escalated: escalated,
            confidence: 0.5
        )
    }
    
    private func planStackRoute(_ request: ModelRouteRequest) -> ModelRouteSelection {
        // Simple routing logic based on task class and requirements
        
        if request.privacyMode || !request.requiresHighReasoning {
            // Use local models for simple tasks or privacy mode
            return ModelRouteSelection(
                layer: .localOllama,
                provider: .localFree,
                model: "llama3.1:8b",
                reason: "Local inference for privacy/cost",
                estimatedCostUsd: 0.0,
                confidence: 0.75,
                escalationPath: ["llama3.1:8b", "gpt-4o"]
            )
        }
        
        if request.requiresHighReasoning {
            return ModelRouteSelection(
                layer: .cloudOpenAI,
                provider: .paidCloud,
                model: "gpt-4o",
                reason: "High reasoning required, using cloud",
                estimatedCostUsd: 0.03,
                confidence: 0.95,
                escalationPath: ["gpt-4o"]
            )
        }
        
        // Default to local
        return ModelRouteSelection(
            layer: .localOllama,
            provider: .localFree,
            model: "llama3.1:8b",
            reason: "Default to local inference",
            estimatedCostUsd: 0.0,
            confidence: 0.8,
            escalationPath: ["llama3.1:8b", "gpt-4o"]
        )
    }
    
    private func mockOutput(request: ModelRouteRequest, selection: ModelRouteSelection) -> String {
        return "[Mock Output] \(request.agentRole ?? "Agent") response for: \(request.input.prefix(50))..."
    }
}
