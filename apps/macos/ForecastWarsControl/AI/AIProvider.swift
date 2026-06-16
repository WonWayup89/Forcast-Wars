import Foundation

// MARK: - AI Provider Protocol

protocol AIProviderProtocol {
    var name: String { get }
    var isAvailable: Bool { get }
    var defaultModel: String { get }
    var costPerToken: Double { get }
    
    func generate(prompt: String, model: String?, temperature: Double, maxTokens: Int) async throws -> AIProviderResult
    func checkAvailability() async -> Bool
}

// MARK: - AI Provider Result

struct AIProviderResult {
    let output: String
    let model: String
    let inputTokens: Int
    let outputTokens: Int
    let latencyMs: Int
    let costUsd: Double
    
    init(
        output: String,
        model: String,
        inputTokens: Int,
        outputTokens: Int,
        latencyMs: Int,
        costUsd: Double
    ) {
        self.output = output
        self.model = model
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.latencyMs = latencyMs
        self.costUsd = costUsd
    }
}

// MARK: - Model Routing Request/Result

enum ModelTaskClass: String, CaseIterable {
    case debateOpening = "debate_opening"
    case debateRebuttal = "debate_rebuttal"
    case debateClosing = "debate_closing"
    case debateFactCheck = "debate_fact_check"
    case debateJudge = "debate_judge"
    case debateNarrate = "debate_narrate"
    
    var displayName: String {
        switch self {
        case .debateOpening: return "Opening Statement"
        case .debateRebuttal: return "Rebuttal"
        case .debateClosing: return "Closing Argument"
        case .debateFactCheck: return "Fact Check"
        case .debateJudge: return "Judge's Decision"
        case .debateNarrate: return "Narration"
        }
    }
    
    var complexity: Int {
        switch self {
        case .debateOpening: return 3
        case .debateRebuttal: return 4
        case .debateClosing: return 3
        case .debateFactCheck: return 2
        case .debateJudge: return 5
        case .debateNarrate: return 1
        }
    }
}

struct ModelRouteRequest {
    let taskClass: ModelTaskClass
    let input: String
    let agentId: UUID
    let agentName: String
    let agentRole: String?
    let requiresHighReasoning: Bool
    let privacyMode: Bool
    let preferredProviders: [ModelPreference]
    let budgetUsd: Double?
    
    init(
        taskClass: ModelTaskClass,
        input: String,
        agentId: UUID,
        agentName: String,
        agentRole: String? = nil,
        requiresHighReasoning: Bool = false,
        privacyMode: Bool = false,
        preferredProviders: [ModelPreference] = [],
        budgetUsd: Double? = nil
    ) {
        self.taskClass = taskClass
        self.input = input
        self.agentId = agentId
        self.agentName = agentName
        self.agentRole = agentRole
        self.requiresHighReasoning = requiresHighReasoning
        self.privacyMode = privacyMode
        self.preferredProviders = preferredProviders
        self.budgetUsd = budgetUsd
    }
}

struct ModelRouteSelection {
    let provider: AIProvider
    let model: String
    let reason: String
    let estimatedCostUsd: Double
    let confidence: Double
    let isEscalation: Bool
}

struct ModelRouteResult {
    let provider: AIProvider
    let model: String
    let output: String
    let inputTokens: Int
    let outputTokens: Int
    let latencyMs: Int
    let costUsd: Double
    let isEscalation: Bool
    let wasMockFallback: Bool
}

// MARK: - Enhanced Model Router

@MainActor
class EnhancedModelRouter: ObservableObject {
    @Published var totalCostUsd: Double = 0
    @Published var totalTokens: Int = 0
    @Published var lastInference: ModelInferenceRecord?
    
    private var providers: [AIProvider: AIProviderProtocol] = [:]
    private var eventBus: EventBus
    
    init(eventBus: EventBus = .shared) {
        self.eventBus = eventBus
        setupProviders()
    }
    
    private func setupProviders() {
        // Ollama (local) - always available if running
        providers[.ollama] = OllamaClient()
        
        // Cloud providers - initialized with empty keys, will be configured via Settings
        providers[.openAI] = OpenAIClient(apiKey: "")
        providers[.anthropic] = AnthropicClient(apiKey: "")
        providers[.groq] = GroqClient(apiKey: "")
        providers[.google] = GoogleClient(apiKey: "")
        providers[.mistral] = MistralClient(apiKey: "")
        providers[.cohere] = CohereClient(apiKey: "")
    }
    
    // MARK: - Configuration
    
    func configureProvider(_ provider: AIProvider, apiKey: String, baseURL: String? = nil) {
        switch provider {
        case .ollama:
            if let url = baseURL {
                providers[provider] = OllamaClient(baseURL: url)
            }
        case .openAI:
            providers[provider] = OpenAIClient(apiKey: apiKey)
        case .anthropic:
            providers[provider] = AnthropicClient(apiKey: apiKey)
        case .groq:
            providers[provider] = GroqClient(apiKey: apiKey)
        case .google:
            providers[provider] = GoogleClient(apiKey: apiKey)
        case .mistral:
            providers[provider] = MistralClient(apiKey: apiKey)
        case .cohere:
            providers[provider] = CohereClient(apiKey: apiKey)
        case .appleFoundation:
            // Apple Foundation models configured separately
            break
        }
    }
    
    // MARK: - Routing
    
    func selectModel(for request: ModelRouteRequest) -> ModelRouteSelection {
        // Priority 1: Check agent's preferred providers
        for preference in request.preferredProviders.sorted(by: { $0.priority < $1.priority }) {
            if let provider = providers[preference.provider], provider.isAvailable {
                // Check budget if specified
                if let budget = request.budgetUsd {
                    let estimatedCost = estimateCost(provider: preference.provider, model: preference.model, input: request.input)
                    guard estimatedCost <= budget else { continue }
                }
                
                // Check capability for task complexity
                let canHandle = canProviderHandleTask(preference.provider, taskClass: request.taskClass)
                guard canHandle else { continue }
                
                return ModelRouteSelection(
                    provider: preference.provider,
                    model: preference.model,
                    reason: "Agent preferred provider \(preference.provider.displayName) (priority \(preference.priority))",
                    estimatedCostUsd: estimateCost(provider: preference.provider, model: preference.model, input: request.input),
                    confidence: providerCapabilityScore(preference.provider, taskClass: request.taskClass),
                    isEscalation: false
                )
            }
        }
        
        // Priority 2: Privacy mode or simple tasks → Local only
        if request.privacyMode || (request.taskClass.complexity <= 2 && !request.requiresHighReasoning) {
            if let ollama = providers[.ollama], ollama.isAvailable {
                return ModelRouteSelection(
                    provider: .ollama,
                    model: ollama.defaultModel,
                    reason: "Privacy mode or simple task - using local Ollama",
                    estimatedCostUsd: 0,
                    confidence: 0.8,
                    isEscalation: false
                )
            }
        }
        
        // Priority 3: High reasoning required → Best available cloud model
        if request.requiresHighReasoning {
            let highQualityProviders: [AIProvider] = [.anthropic, .openAI, .groq]
            for providerType in highQualityProviders {
                if let provider = providers[providerType], provider.isAvailable {
                    return ModelRouteSelection(
                        provider: providerType,
                        model: provider.defaultModel,
                        reason: "High reasoning required - using \(providerType.displayName)",
                        estimatedCostUsd: estimateCost(provider: providerType, model: provider.defaultModel, input: request.input),
                        confidence: 0.95,
                        isEscalation: false
                    )
                }
            }
        }
        
        // Priority 4: Default to Ollama if available
        if let ollama = providers[.ollama], ollama.isAvailable {
            return ModelRouteSelection(
                provider: .ollama,
                model: ollama.defaultModel,
                reason: "Default to local inference",
                estimatedCostUsd: 0,
                confidence: 0.75,
                isEscalation: false
            )
        }
        
        // Priority 5: Any available cloud provider
        for (providerType, provider) in providers where providerType != .ollama {
            if provider.isAvailable {
                return ModelRouteSelection(
                    provider: providerType,
                    model: provider.defaultModel,
                    reason: "Fallback to available cloud provider",
                    estimatedCostUsd: estimateCost(provider: providerType, model: provider.defaultModel, input: request.input),
                    confidence: 0.85,
                    isEscalation: false
                )
            }
        }
        
        // Priority 6: Mock fallback
        return ModelRouteSelection(
            provider: .ollama,
            model: "mock",
            reason: "No providers available - using mock",
            estimatedCostUsd: 0,
            confidence: 0.5,
            isEscalation: false
        )
    }
    
    func run(request: ModelRouteRequest) async -> ModelRouteResult {
        let startTime = Date()
        let selection = selectModel(for: request)
        
        // Try primary selection
        if let provider = providers[selection.provider] {
            do {
                let result = try await provider.generate(
                    prompt: request.input,
                    model: selection.model == provider.defaultModel ? nil : selection.model,
                    temperature: 0.7,
                    maxTokens: 2048
                )
                
                let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)
                
                // Track costs
                totalCostUsd += result.costUsd
                totalTokens += result.inputTokens + result.outputTokens
                
                // Record inference
                let record = ModelInferenceRecord(
                    agentId: request.agentId,
                    agentName: request.agentName,
                    provider: selection.provider,
                    model: result.model,
                    taskClass: request.taskClass,
                    inputTokens: result.inputTokens,
                    outputTokens: result.outputTokens,
                    latencyMs: latencyMs,
                    costUsd: result.costUsd,
                    timestamp: Date()
                )
                lastInference = record
                
                // Publish event
                eventBus.publishModelInference(
                    agentId: request.agentId,
                    provider: selection.provider.rawValue,
                    model: result.model,
                    inputTokens: result.inputTokens,
                    outputTokens: result.outputTokens,
                    latencyMs: latencyMs,
                    costUsd: result.costUsd
                )
                
                return ModelRouteResult(
                    provider: selection.provider,
                    model: result.model,
                    output: result.output,
                    inputTokens: result.inputTokens,
                    outputTokens: result.outputTokens,
                    latencyMs: latencyMs,
                    costUsd: result.costUsd,
                    isEscalation: selection.isEscalation,
                    wasMockFallback: false
                )
                
            } catch {
                // Escalate to next available provider
                return await escalate(request: request, failedProvider: selection.provider, startTime: startTime)
            }
        }
        
        // If no provider available, use mock
        return mockResult(request: request, startTime: startTime)
    }
    
    private func escalate(request: ModelRouteRequest, failedProvider: AIProvider, startTime: Date) async -> ModelRouteResult {
        // Try each remaining provider in priority order
        let escalationOrder: [AIProvider] = [.groq, .openAI, .anthropic, .google, .mistral, .ollama]
        
        for providerType in escalationOrder where providerType != failedProvider {
            if let provider = providers[providerType], provider.isAvailable {
                do {
                    let result = try await provider.generate(
                        prompt: request.input,
                        model: nil,
                        temperature: 0.7,
                        maxTokens: 2048
                    )
                    
                    let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)
                    totalCostUsd += result.costUsd
                    totalTokens += result.inputTokens + result.outputTokens
                    
                    eventBus.publishModelInference(
                        agentId: request.agentId,
                        provider: providerType.rawValue,
                        model: result.model,
                        inputTokens: result.inputTokens,
                        outputTokens: result.outputTokens,
                        latencyMs: latencyMs,
                        costUsd: result.costUsd
                    )
                    
                    return ModelRouteResult(
                        provider: providerType,
                        model: result.model,
                        output: result.output,
                        inputTokens: result.inputTokens,
                        outputTokens: result.outputTokens,
                        latencyMs: latencyMs,
                        costUsd: result.costUsd,
                        isEscalation: true,
                        wasMockFallback: false
                    )
                    
                } catch {
                    continue
                }
            }
        }
        
        // All providers failed - use mock
        return mockResult(request: request, startTime: startTime)
    }
    
    private func mockResult(request: ModelRouteRequest, startTime: Date) -> ModelRouteResult {
        let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)
        let output = generateMockOutput(for: request)
        
        return ModelRouteResult(
            provider: .ollama,
            model: "mock",
            output: output,
            inputTokens: request.input.count / 4,
            outputTokens: output.count / 4,
            latencyMs: latencyMs,
            costUsd: 0,
            isEscalation: false,
            wasMockFallback: true
        )
    }
    
    // MARK: - Helpers
    
    private func estimateCost(provider: AIProvider, model: String, input: String) -> Double {
        let estimatedTokens = input.count / 4
        let outputTokens = 500 // Assume average output
        
        switch provider {
        case .ollama:
            return 0
        case .openAI:
            if model.contains("gpt-4") {
                return Double(estimatedTokens) * 0.00003 + Double(outputTokens) * 0.00006
            } else {
                return Double(estimatedTokens) * 0.000005 + Double(outputTokens) * 0.000015
            }
        case .anthropic:
            return Double(estimatedTokens) * 0.000008 + Double(outputTokens) * 0.000024
        case .groq:
            return Double(estimatedTokens) * 0.0000005 + Double(outputTokens) * 0.000001
        case .google:
            return Double(estimatedTokens) * 0.00000125 + Double(outputTokens) * 0.000005
        case .mistral:
            return Double(estimatedTokens) * 0.000002 + Double(outputTokens) * 0.000006
        case .cohere:
            return Double(estimatedTokens) * 0.0000015 + Double(outputTokens) * 0.000002
        case .appleFoundation:
            return 0
        }
    }
    
    private func canProviderHandleTask(_ provider: AIProvider, taskClass: ModelTaskClass) -> Bool {
        // All providers can handle all tasks in V1
        // In future, could restrict based on provider capabilities
        return true
    }
    
    private func providerCapabilityScore(_ provider: AIProvider, taskClass: ModelTaskClass) -> Double {
        let baseScore: Double = {
            switch provider {
            case .anthropic: return 0.95
            case .openAI: return 0.93
            case .groq: return 0.90
            case .google: return 0.88
            case .mistral: return 0.85
            case .cohere: return 0.82
            case .ollama: return 0.75
            case .appleFoundation: return 0.70
            }
        }()
        
        // Adjust based on task complexity
        let complexityPenalty = Double(taskClass.complexity - 3) * 0.02
        return max(0.5, min(0.99, baseScore - complexityPenalty))
    }
    
    private func generateMockOutput(for request: ModelRouteRequest) -> String {
        let agentName = request.agentName
        let role = request.agentRole ?? "debater"
        
        switch request.taskClass {
        case .debateOpening:
            return "[Mock] \(agentName) presents their opening argument on the topic, establishing their position with key points and initial reasoning."
        case .debateRebuttal:
            return "[Mock] \(agentName) responds to the opponent's arguments, identifying weaknesses and reinforcing their own position."
        case .debateClosing:
            return "[Mock] \(agentName) delivers a compelling closing statement, summarizing their case and making a final appeal."
        case .debateFactCheck:
            return "[Mock] Fact check: The claim appears to be partially accurate based on available information."
        case .debateJudge:
            return "[Mock] Based on the arguments presented, I find the affirmative case more convincing due to stronger evidence and logical consistency."
        case .debateNarrate:
            return "[Mock] Round \(request.taskClass.rawValue) complete. \(agentName) has presented their argument."
        }
    }
    
    // MARK: - Availability Check
    
    func checkAllProviders() async -> [AIProvider: Bool] {
        var results: [AIProvider: Bool] = [:]
        
        for (providerType, provider) in providers {
            results[providerType] = await provider.checkAvailability()
        }
        
        return results
    }
    
    func getAvailableProviders() -> [AIProvider] {
        providers.filter { $0.value.isAvailable }.map { $0.key }
    }
}

// MARK: - Model Inference Record

struct ModelInferenceRecord: Identifiable {
    let id = UUID()
    let agentId: UUID
    let agentName: String
    let provider: AIProvider
    let model: String
    let taskClass: ModelTaskClass
    let inputTokens: Int
    let outputTokens: Int
    let latencyMs: Int
    let costUsd: Double
    let timestamp: Date
}
