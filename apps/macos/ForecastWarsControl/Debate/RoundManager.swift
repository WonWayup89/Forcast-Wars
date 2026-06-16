import Foundation

// MARK: - Round Manager

@MainActor
class RoundManager {
    private let debate: RunningDebate
    private let modelRouter: EnhancedModelRouter
    private let eventBus: EventBus
    private let database: LocalDatabase
    
    init(
        debate: RunningDebate,
        modelRouter: EnhancedModelRouter,
        eventBus: EventBus,
        database: LocalDatabase
    ) {
        self.debate = debate
        self.modelRouter = modelRouter
        self.eventBus = eventBus
        self.database = database
    }
    
    // MARK: - Run Round
    
    func runRound(roundNumber: Int) async throws {
        print("🥊 Round \(roundNumber) starting for debate: \(debate.topic)")
        
        // Determine which side goes first (alternate each round)
        let affirmativeFirst = roundNumber % 2 == 1
        
        if affirmativeFirst {
            // Affirmative goes first
            try await runAffirmativeTurn(roundNumber: roundNumber)
            try await runNegativeTurn(roundNumber: roundNumber, rebutting: true)
        } else {
            // Negative goes first (rebuttal round)
            try await runNegativeTurn(roundNumber: roundNumber, rebutting: false)
            try await runAffirmativeTurn(roundNumber: roundNumber)
        }
        
        // Publish round completed event
        let messages = database.loadDebateMessages(debateId: debate.id)
        let roundMessages = messages.filter { $0.roundNumber == roundNumber }
        
        if let affirmativeMessage = roundMessages.first(where: { $0.side == .yes }),
           let negativeMessage = roundMessages.first(where: { $0.side == .no }) {
            
            eventBus.publish(.roundCompleted(RoundCompletedEvent(
                debateId: debate.id,
                roundNumber: roundNumber,
                affirmativeArgument: affirmativeMessage.content,
                negativeArgument: negativeMessage.content,
                affirmativeConfidence: affirmativeMessage.confidence,
                negativeConfidence: negativeMessage.confidence,
                timestamp: Date()
            )))
        }
    }
    
    // MARK: - Agent Turns
    
    private func runAffirmativeTurn(roundNumber: Int) async throws {
        print("🟢 Affirmative turn: \(debate.affirmativeAgent.name)")
        
        // Build prompt
        let prompt = buildAffirmativePrompt(
            topic: debate.topic,
            agent: debate.affirmativeAgent,
            roundNumber: roundNumber,
            previousMessages: database.loadDebateMessages(debateId: debate.id)
        )
        
        // Generate argument
        let result = try await generateArgument(
            agent: debate.affirmativeAgent,
            prompt: prompt,
            taskClass: roundNumber == 1 ? .debateOpening : .debateRebuttal,
            side: .yes,
            roundNumber: roundNumber
        )
        
        // Calculate confidence
        let confidence = calculateConfidence(
            output: result.output,
            latencyMs: result.latencyMs,
            provider: result.provider
        )
        
        // Save message
        let message = LocalDebateMessage(
            id: UUID(),
            debateId: debate.id,
            agentId: debate.affirmativeAgent.id,
            side: .yes,
            roundNumber: roundNumber,
            content: result.output,
            confidence: confidence,
            tokensUsed: result.inputTokens + result.outputTokens,
            latencyMs: result.latencyMs,
            createdAt: Date()
        )
        
        try database.saveDebateMessage(message)
        
        // Publish event
        eventBus.publishArgumentSubmitted(
            debateId: debate.id,
            agentId: debate.affirmativeAgent.id,
            side: .yes,
            roundNumber: roundNumber,
            content: result.output,
            confidence: confidence,
            latencyMs: result.latencyMs
        )
        
        print("✅ Affirmative argument generated (\(result.output.count) chars, \(confidence) confidence)")
    }
    
    private func runNegativeTurn(roundNumber: Int, rebutting: Bool) async throws {
        print("🔴 Negative turn: \(debate.negativeAgent.name)")
        
        // Build prompt
        let prompt = buildNegativePrompt(
            topic: debate.topic,
            agent: debate.negativeAgent,
            roundNumber: roundNumber,
            rebutting: rebutting,
            previousMessages: database.loadDebateMessages(debateId: debate.id)
        )
        
        // Generate argument
        let result = try await generateArgument(
            agent: debate.negativeAgent,
            prompt: prompt,
            taskClass: roundNumber == 1 && !rebutting ? .debateOpening : .debateRebuttal,
            side: .no,
            roundNumber: roundNumber
        )
        
        // Calculate confidence
        let confidence = calculateConfidence(
            output: result.output,
            latencyMs: result.latencyMs,
            provider: result.provider
        )
        
        // Save message
        let message = LocalDebateMessage(
            id: UUID(),
            debateId: debate.id,
            agentId: debate.negativeAgent.id,
            side: .no,
            roundNumber: roundNumber,
            content: result.output,
            confidence: confidence,
            tokensUsed: result.inputTokens + result.outputTokens,
            latencyMs: result.latencyMs,
            createdAt: Date()
        )
        
        try database.saveDebateMessage(message)
        
        // Publish event
        eventBus.publishArgumentSubmitted(
            debateId: debate.id,
            agentId: debate.negativeAgent.id,
            side: .no,
            roundNumber: roundNumber,
            content: result.output,
            confidence: confidence,
            latencyMs: result.latencyMs
        )
        
        print("✅ Negative argument generated (\(result.output.count) chars, \(confidence) confidence)")
    }
    
    // MARK: - Argument Generation
    
    private func generateArgument(
        agent: AgentProfile,
        prompt: String,
        taskClass: ModelTaskClass,
        side: DebateSide,
        roundNumber: Int
    ) async throws -> ModelRouteResult {
        
        let request = ModelRouteRequest(
            taskClass: taskClass,
            input: prompt,
            agentId: agent.id,
            agentName: agent.name,
            agentRole: agent.specialty,
            requiresHighReasoning: roundNumber > 1, // Later rounds need more reasoning
            privacyMode: false,
            preferredProviders: agent.modelPreferences,
            budgetUsd: 0.50 // 50 cents per argument max
        )
        
        let result = await modelRouter.run(request: request)
        
        // Log to database if it was a real inference
        if !result.wasMockFallback {
            try database.logModelInference(
                agentId: agent.id,
                debateId: debate.id,
                provider: result.provider.rawValue,
                model: result.model,
                inputTokens: result.inputTokens,
                outputTokens: result.outputTokens,
                latencyMs: result.latencyMs,
                costUsd: result.costUsd
            )
        }
        
        return result
    }
    
    // MARK: - Prompt Building
    
    private func buildAffirmativePrompt(
        topic: String,
        agent: AgentProfile,
        roundNumber: Int,
        previousMessages: [LocalDebateMessage]
    ) -> String {
        let specialty = agent.specialty
        let name = agent.name
        
        var prompt = """
        You are \(name), a \(specialty), participating in a debate on the topic:
        "\(topic)"
        
        You are arguing in the AFFIRMATIVE (supporting this position).
        
        """
        
        if roundNumber == 1 {
            // Opening statement
            prompt += """
            This is your OPENING STATEMENT (Round 1).
            
            Present your strongest arguments in favor of the position. Include:
            - 2-3 key points supporting your stance
            - Evidence or reasoning for each point
            - A compelling conclusion
            
            Be persuasive but respectful. Length: 200-400 words.
            """
        } else {
            // Rebuttal
            let opponentMessages = previousMessages.filter { $0.side == .no }
            if let lastOpponentMessage = opponentMessages.last {
                prompt += """
                This is ROUND \(roundNumber). Your opponent just argued:
                
                "\(lastOpponentMessage.content)"
                
                Respond with a rebuttal that:
                - Identifies weaknesses in their argument
                - Reinforces your position
                - Presents counter-evidence where applicable
                
                Be sharp but professional. Length: 200-400 words.
                """
            }
        }
        
        prompt += """
        
        Speak in your authentic voice as a \(specialty). Draw on your expertise.
        """
        
        return prompt
    }
    
    private func buildNegativePrompt(
        topic: String,
        agent: AgentProfile,
        roundNumber: Int,
        rebutting: Bool,
        previousMessages: [LocalDebateMessage]
    ) -> String {
        let specialty = agent.specialty
        let name = agent.name
        
        var prompt = """
        You are \(name), a \(specialty), participating in a debate on the topic:
        "\(topic)"
        
        You are arguing in the NEGATIVE (opposing this position).
        
        """
        
        if roundNumber == 1 && !rebutting {
            // Opening statement (going second)
            let opponentMessages = previousMessages.filter { $0.side == .yes }
            if let lastOpponentMessage = opponentMessages.last {
                prompt += """
                This is your OPENING STATEMENT (Round 1). 
                
                Your opponent just argued:
                "\(lastOpponentMessage.content)"
                
                Present your case AGAINST the position:
                - Address their points if applicable
                - Present 2-3 counter-arguments
                - Explain why the opposing position is wrong
                
                Be persuasive but respectful. Length: 200-400 words.
                """
            }
        } else {
            // Rebuttal
            let opponentMessages = previousMessages.filter { $0.side == .yes }
            if let lastOpponentMessage = opponentMessages.last {
                prompt += """
                This is ROUND \(roundNumber). Your opponent just argued:
                
                "\(lastOpponentMessage.content)"
                
                Respond with a rebuttal that:
                - Identifies flaws in their reasoning
                - Strengthens your opposing position
                - Presents evidence against their claims
                
                Be sharp but professional. Length: 200-400 words.
                """
            }
        }
        
        prompt += """
        
        Speak in your authentic voice as a \(specialty). Draw on your expertise.
        """
        
        return prompt
    }
    
    // MARK: - Confidence Calculation
    
    private func calculateConfidence(output: String, latencyMs: Int, provider: AIProvider) -> Double {
        var score: Double = 0.5
        
        // Length factor (longer = more confident, up to a point)
        let length = output.count
        if length > 1000 {
            score += 0.15
        } else if length > 500 {
            score += 0.10
        } else if length > 200 {
            score += 0.05
        }
        
        // Speed factor (faster = more confident)
        if latencyMs < 1000 {
            score += 0.10
        } else if latencyMs < 3000 {
            score += 0.05
        }
        
        // Provider quality factor
        switch provider {
        case .anthropic, .openAI:
            score += 0.10
        case .groq:
            score += 0.05
        default:
            break
        }
        
        // Content quality heuristics
        let hasEvidence = output.lowercased().contains("evidence") || 
                         output.lowercased().contains("study") ||
                         output.lowercased().contains("data")
        if hasEvidence {
            score += 0.10
        }
        
        let hasStructure = output.contains(".") && output.components(separatedBy: ".").count > 3
        if hasStructure {
            score += 0.05
        }
        
        return min(0.99, max(0.1, score))
    }
}

// MARK: - Supporting Types

enum ArgumentType {
    case opening
    case rebuttal
    case closing
}

struct ArgumentQuality {
    let clarity: Double
    let evidence: Double
    let persuasiveness: Double
    let originality: Double
    
    var overallScore: Double {
        (clarity + evidence + persuasiveness + originality) / 4.0
    }
}
