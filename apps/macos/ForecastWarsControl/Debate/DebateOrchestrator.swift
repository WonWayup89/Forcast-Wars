import Foundation

protocol DebateOrchestratorDelegate: AnyObject {
    func debateOrchestrator(_ orchestrator: DebateOrchestrator, didStartDebate debateId: String)
    func debateOrchestrator(_ orchestrator: DebateOrchestrator, didAdvanceRound debateId: String, round: Int, roundType: RoundType)
    func debateOrchestrator(_ orchestrator: DebateOrchestrator, didCompleteTurn debateId: String, agentId: String, content: String)
    func debateOrchestrator(_ orchestrator: DebateOrchestrator, didEncounterError debateId: String, error: Error)
}

struct DebateOrchestratorConfig {
    let autoAdvanceRounds: Bool
    let autoResolveOnTimeout: Bool
    let factCheckEnabled: Bool
    let judgeEnabled: Bool
    
    static let `default` = DebateOrchestratorConfig(
        autoAdvanceRounds: false,
        autoResolveOnTimeout: false,
        factCheckEnabled: true,
        judgeEnabled: true
    )
}

class DebateOrchestrator {
    weak var delegate: DebateOrchestratorDelegate?
    
    private let modelRouter: ModelRouter
    private let supabaseClient: SupabaseClient?
    private let config: DebateOrchestratorConfig
    
    private var activeDebates: [String: ActiveDebate] = [:]
    private let debateQueue = DispatchQueue(label: "com.forecastwars.debate", qos: .userInitiated)
    
    init(
        modelRouter: ModelRouter,
        supabaseClient: SupabaseClient? = nil,
        config: DebateOrchestratorConfig = .default
    ) {
        self.modelRouter = modelRouter
        self.supabaseClient = supabaseClient
        self.config = config
    }
    
    // MARK: - Debate Lifecycle
    
    func startDebate(
        predictionId: String,
        predictionSlug: String,
        title: String,
        description: String,
        yesPosition: String,
        noPosition: String,
        affirmativeAgentId: String = "agt_athena",
        negativeAgentId: String = "agt_prometheus",
        debateRoomId: String? = nil
    ) async throws -> String {
        let debateId = debateRoomId ?? "debate_\(UUID().uuidString.prefix(8))"
        
        let debate = ActiveDebate(
            id: debateId,
            predictionId: predictionId,
            predictionSlug: predictionSlug,
            title: title,
            description: description,
            yesPosition: yesPosition,
            noPosition: noPosition,
            affirmativeAgentId: affirmativeAgentId,
            negativeAgentId: negativeAgentId,
            currentRound: 1,
            status: .active,
            roundType: .opening
        )
        
        activeDebates[debateId] = debate
        
        await MainActor.run {
            delegate?.debateOrchestrator(self, didStartDebate: debateId)
        }
        
        // Run opening round
        try await runOpeningRound(debateId: debateId)
        
        return debateId
    }
    
    func pauseDebate(debateId: String) {
        guard var debate = activeDebates[debateId] else { return }
        debate.status = .paused(activeRound: debate.currentRound)
        debate.pausedAt = Date()
        activeDebates[debateId] = debate
    }
    
    func resumeDebate(debateId: String) async throws {
        guard var debate = activeDebates[debateId] else {
            throw DebateError.debateNotFound
        }
        
        debate.status = .active
        debate.pausedAt = nil
        activeDebates[debateId] = debate
        
        // Resume from current round
        try await advanceRound(debateId: debateId)
    }
    
    func advanceRound(debateId: String) async throws {
        guard let debate = activeDebates[debateId] else {
            throw DebateError.debateNotFound
        }
        
        let nextRound = debate.currentRound + 1
        let nextRoundType = roundType(for: nextRound)
        
        // Update debate state
        var updatedDebate = debate
        updatedDebate.currentRound = nextRound
        updatedDebate.roundType = nextRoundType
        activeDebates[debateId] = updatedDebate
        
        await MainActor.run {
            delegate?.debateOrchestrator(self, didAdvanceRound: debateId, round: nextRound, roundType: nextRoundType)
        }
        
        // Run the round
        switch nextRoundType {
        case .rebuttal:
            try await runRebuttalRound(debateId: debateId)
        case .closing:
            try await runClosingRound(debateId: debateId)
        case .factCheck:
            if config.factCheckEnabled {
                try await runFactCheck(debateId: debateId)
            }
        case .judge:
            if config.judgeEnabled {
                try await runJudgeVerdict(debateId: debateId)
            }
        default:
            break
        }
    }
    
    // MARK: - Round Execution
    
    private func runOpeningRound(debateId: String) async throws {
        guard let debate = activeDebates[debateId] else { return }
        
        let context = "YES: \(debate.yesPosition)\nNO: \(debate.noPosition)"
        
        // Run both agents concurrently
        async let yesTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            agentName: "Athena",
            side: .yes,
            role: .affirmative,
            roundType: .opening,
            topic: debate.title,
            context: context
        )
        
        async let noTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            agentName: "Prometheus",
            side: .no,
            role: .negative,
            roundType: .opening,
            topic: debate.title,
            context: context
        )
        
        let (yesResult, noResult) = try await (yesTurn, noTurn)
        
        // Save messages to Supabase
        try await saveMessage(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            side: .yes,
            type: "opening",
            content: yesResult.content,
            confidence: yesResult.confidenceScore
        )
        
        try await saveMessage(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            side: .no,
            type: "opening",
            content: noResult.content,
            confidence: noResult.confidenceScore
        )
    }
    
    private func runRebuttalRound(debateId: String) async throws {
        guard let debate = activeDebates[debateId] else { return }
        
        // Get previous messages for context
        let context = "Rebuttal round. Address the opponent's opening arguments."
        
        async let yesTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            agentName: "Athena",
            side: .yes,
            role: .affirmative,
            roundType: .rebuttal,
            topic: debate.title,
            context: context
        )
        
        async let noTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            agentName: "Prometheus",
            side: .no,
            role: .negative,
            roundType: .rebuttal,
            topic: debate.title,
            context: context
        )
        
        let (yesResult, noResult) = try await (yesTurn, noTurn)
        
        try await saveMessage(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            side: .yes,
            type: "rebuttal",
            content: yesResult.content,
            confidence: yesResult.confidenceScore
        )
        
        try await saveMessage(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            side: .no,
            type: "rebuttal",
            content: noResult.content,
            confidence: noResult.confidenceScore
        )
    }
    
    private func runClosingRound(debateId: String) async throws {
        guard let debate = activeDebates[debateId] else { return }
        
        let context = "Closing arguments. Summarize your position and make a final persuasive appeal."
        
        async let yesTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            agentName: "Athena",
            side: .yes,
            role: .affirmative,
            roundType: .closing,
            topic: debate.title,
            context: context
        )
        
        async let noTurn = runAgentTurn(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            agentName: "Prometheus",
            side: .no,
            role: .negative,
            roundType: .closing,
            topic: debate.title,
            context: context
        )
        
        let (yesResult, noResult) = try await (yesTurn, noTurn)
        
        try await saveMessage(
            debateId: debateId,
            agentId: debate.affirmativeAgentId,
            side: .yes,
            type: "closing",
            content: yesResult.content,
            confidence: yesResult.confidenceScore
        )
        
        try await saveMessage(
            debateId: debateId,
            agentId: debate.negativeAgentId,
            side: .no,
            type: "closing",
            content: noResult.content,
            confidence: noResult.confidenceScore
        )
    }
    
    private func runFactCheck(debateId: String) async throws {
        // Fact check implementation
    }
    
    private func runJudgeVerdict(debateId: String) async throws {
        // Judge verdict implementation
    }
    
    // MARK: - Agent Turn
    
    private func runAgentTurn(
        debateId: String,
        agentId: String,
        agentName: String,
        side: DebateSide,
        role: DebateRole,
        roundType: RoundType,
        topic: String,
        context: String
    ) async throws -> AgentTurnResult {
        let prompt = buildDebatePrompt(
            agentName: agentName,
            role: role,
            side: side,
            topic: topic,
            roundType: roundType,
            context: context
        )
        
        let taskClass: ModelTaskClass = {
            switch roundType {
            case .opening: return .debateOpening
            case .rebuttal: return .debateRebuttal
            case .closing: return .debateClosing
            default: return .debateOpening
            }
        }()
        
        let request = ModelRouteRequest(
            taskClass: taskClass,
            input: prompt,
            agentRole: role.rawValue,
            requiresHighReasoning: true
        )
        
        let result = await modelRouter.run(request: request)
        
        let confidenceScore = Int(result.confidence * 100)
        
        await MainActor.run {
            delegate?.debateOrchestrator(
                self,
                didCompleteTurn: debateId,
                agentId: agentId,
                content: result.output
            )
        }
        
        return AgentTurnResult(
            content: result.output,
            confidenceScore: confidenceScore,
            model: result.model,
            latencyMs: result.latencyMs
        )
    }
    
    // MARK: - Helpers
    
    private func saveMessage(
        debateId: String,
        agentId: String,
        side: DebateSide,
        type: String,
        content: String,
        confidence: Int
    ) async throws {
        // Save to Supabase via client
    }
    
    private func roundType(for round: Int) -> RoundType {
        switch round {
        case 1: return .opening
        case 2: return .rebuttal
        case 3: return .closing
        case 4: return .factCheck
        case 5: return .judge
        default: return .opening
        }
    }
    
    private func buildDebatePrompt(
        agentName: String,
        role: DebateRole,
        side: DebateSide,
        topic: String,
        roundType: RoundType,
        context: String
    ) -> String {
        return """
        You are \(agentName), a \(role.rawValue) debating on the \(side.rawValue.uppercased()) side of the topic: "\(topic)"
        
        Current round: \(roundType.rawValue.capitalized)
        Context: \(context)
        
        Generate a compelling \(roundType.rawValue) argument (200-400 words). Be persuasive, provide evidence-based reasoning, and address the core aspects of the prediction.
        """
    }
}

// MARK: - Supporting Types

struct ActiveDebate {
    let id: String
    let predictionId: String
    let predictionSlug: String
    let title: String
    let description: String
    let yesPosition: String
    let noPosition: String
    let affirmativeAgentId: String
    let negativeAgentId: String
    var currentRound: Int
    var status: OrchestratorDebateStatus
    var roundType: RoundType
    var pausedAt: Date?
}

enum OrchestratorDebateStatus {
    case active
    case paused(activeRound: Int)
    case completed
}

enum DebateRole: String {
    case affirmative = "Affirmative Agent"
    case negative = "Negative Agent"
    case factCheck = "Fact-Check Agent"
    case judge = "Judge Agent"
    case narrator = "Narrator Agent"
}

struct AgentTurnResult {
    let content: String
    let confidenceScore: Int
    let model: String
    let latencyMs: Int
}

enum DebateError: Error {
    case debateNotFound
    case invalidRound
    case agentTurnFailed
    case saveFailed
}
