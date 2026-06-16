import Foundation
import Combine

// MARK: - Debate Engine

@MainActor
class DebateEngine: ObservableObject {
    @Published var activeDebates: [RunningDebate] = []
    @Published var isRunning = false
    @Published var lastError: Error?
    
    private let modelRouter: EnhancedModelRouter
    private let agentRegistry: AgentRegistry
    private let eventBus: EventBus
    private let database: LocalDatabase
    private var roundManagers: [UUID: RoundManager] = [:]
    private var runningTasks: [UUID: Task<Void, Never>] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    init(
        modelRouter: EnhancedModelRouter,
        agentRegistry: AgentRegistry = .shared,
        eventBus: EventBus = .shared,
        database: LocalDatabase = .shared
    ) {
        self.modelRouter = modelRouter
        self.agentRegistry = agentRegistry
        self.eventBus = eventBus
        self.database = database
        
        // Listen for debate events
        setupEventListeners()
    }
    
    // MARK: - Event Listeners
    
    private func setupEventListeners() {
        // Listen for debate started events
        _ = eventBus.subscribe(eventType: "debate.started") { [weak self] event in
            Task { @MainActor in
                if case .debateStarted(let startedEvent) = event {
                    await self?.onDebateStarted(startedEvent)
                }
            }
        }
        
        // Listen for debate completed events
        _ = eventBus.subscribe(eventType: "debate.completed") { [weak self] event in
            Task { @MainActor in
                if case .debateCompleted(let completedEvent) = event {
                    await self?.onDebateCompleted(completedEvent)
                }
            }
        }
    }
    
    private func onDebateStarted(_ event: DebateStartedEvent) async {
        print("🎯 Debate started: \(event.topic)")
    }
    
    private func onDebateCompleted(_ event: DebateCompletedEvent) async {
        print("🏁 Debate completed: \(event.debateId)")
        
        // Update agent records
        if let debate = activeDebates.first(where: { $0.id == event.debateId }) {
            if let winningSide = event.winningSide {
                // Someone won — record winner and loser
                if let winnerId = event.winnerId {
                    try? await agentRegistry.recordDebateOutcome(agentId: winnerId, outcome: .win)
                }
                let loserId = (winningSide == .yes) ? debate.negativeAgent.id : debate.affirmativeAgent.id
                try? await agentRegistry.recordDebateOutcome(agentId: loserId, outcome: .loss)
            } else {
                // Draw — record both agents
                try? await agentRegistry.recordDebateOutcome(agentId: debate.affirmativeAgent.id, outcome: .draw)
                try? await agentRegistry.recordDebateOutcome(agentId: debate.negativeAgent.id, outcome: .draw)
            }
        }
        
        // Remove from active debates
        activeDebates.removeAll { $0.id == event.debateId }
        roundManagers.removeValue(forKey: event.debateId)
        runningTasks.removeValue(forKey: event.debateId)
    }
    
    // MARK: - Start Debate
    
    func startDebate(
        topic: String,
        affirmativeAgentId: UUID,
        negativeAgentId: UUID,
        rounds: Int = 3
    ) async throws -> RunningDebate {
        
        // Load agents
        guard let affirmativeAgent = agentRegistry.getAgent(id: affirmativeAgentId),
              let negativeAgent = agentRegistry.getAgent(id: negativeAgentId) else {
            throw DebateEngineError.agentNotFound
        }
        
        guard affirmativeAgent.isActive && negativeAgent.isActive else {
            throw DebateEngineError.agentInactive
        }
        
        // Create debate
        let debate = RunningDebate(
            id: UUID(),
            topic: topic,
            affirmativeAgent: affirmativeAgent,
            negativeAgent: negativeAgent,
            startTime: Date(),
            totalRounds: rounds,
            currentRound: 0,
            messages: [],
            status: .pending,
            totalCostUsd: 0,
            spectators: 0
        )
        
        // Save to database
        try database.saveDebate(debate)
        
        // Add to active debates
        activeDebates.append(debate)
        
        // Publish event
        eventBus.publishDebateStarted(
            debateId: debate.id,
            topic: topic,
            affirmativeAgentId: affirmativeAgentId,
            negativeAgentId: negativeAgentId,
            rounds: rounds
        )
        
        // Start the debate
        let task = Task { await runDebate(debate) }
        runningTasks[debate.id] = task

        return debate
    }
    
    // MARK: - Run Debate
    
    private func runDebate(_ debate: RunningDebate) async {
        isRunning = true
        defer { isRunning = false }
        
        // Update status to active
        updateDebateStatus(debateId: debate.id, status: .active)
        
        // Create round manager
        let roundManager = RoundManager(
            debate: debate,
            modelRouter: modelRouter,
            eventBus: eventBus,
            database: database
        )
        roundManagers[debate.id] = roundManager
        
        // Run each round
        for roundNumber in 1...debate.totalRounds {
            // Update current round
            updateCurrentRound(debateId: debate.id, round: roundNumber)
            
            // Run the round
            do {
                try await roundManager.runRound(roundNumber: roundNumber)
            } catch {
                lastError = error
                updateDebateStatus(debateId: debate.id, status: .paused)
                return
            }
            
            // Brief pause between rounds for dramatic effect
            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            if Task.isCancelled { return }
        }
        
        // Determine winner
        let outcome = determineWinner(debate: debate)
        
        // Complete the debate
        let duration = Int(Date().timeIntervalSince(debate.startTime))
        let totalCost = database.getTotalCostForDebate(debateId: debate.id)
        
        eventBus.publishDebateCompleted(
            debateId: debate.id,
            winnerId: outcome.winner?.id,
            winningSide: outcome.winningSide,
            finalScore: outcome.scores,
            totalRounds: debate.totalRounds,
            durationSeconds: duration
        )
        
        // Save to database
        try? database.completeDebate(
            id: debate.id,
            winnerId: outcome.winner?.id,
            winningSide: outcome.winningSide,
            finalScore: outcome.scores,
            durationSeconds: duration
        )
    }
    
    // MARK: - Winner Determination
    
    private func determineWinner(debate: RunningDebate) -> DebateOutcome {
        let messages = database.loadDebateMessages(debateId: debate.id)
        
        // Calculate scores based on confidence and argument quality
        var affirmativeScore: Double = 0
        var negativeScore: Double = 0
        
        for message in messages {
            let baseScore = message.confidence * 100
            let lengthBonus = min(Double(message.content.count) / 1000.0, 20) // Up to 20 points for thoroughness
            
            if message.side == .yes {
                affirmativeScore += baseScore + lengthBonus
            } else {
                negativeScore += baseScore + lengthBonus
            }
        }
        
        // Normalize by number of arguments
        let affirmativeCount = messages.filter { $0.side == .yes }.count
        let negativeCount = messages.filter { $0.side == .no }.count
        
        if affirmativeCount > 0 {
            affirmativeScore /= Double(affirmativeCount)
        }
        if negativeCount > 0 {
            negativeScore /= Double(negativeCount)
        }
        
        // Determine winner
        let winner: AgentProfile?
        let winningSide: DebateSide?
        
        if affirmativeScore > negativeScore {
            winner = debate.affirmativeAgent
            winningSide = .yes
        } else if negativeScore > affirmativeScore {
            winner = debate.negativeAgent
            winningSide = .no
        } else {
            winner = nil
            winningSide = nil
        }
        
        return DebateOutcome(
            winner: winner,
            winningSide: winningSide,
            scores: (affirmative: affirmativeScore, negative: negativeScore)
        )
    }
    
    // MARK: - Debate Control
    
    func pauseDebate(id: UUID) {
        runningTasks[id]?.cancel()
        runningTasks.removeValue(forKey: id)
        updateDebateStatus(debateId: id, status: .paused)
    }

    func resumeDebate(id: UUID) {
        updateDebateStatus(debateId: id, status: .active)
    }

    func stopDebate(id: UUID) {
        runningTasks[id]?.cancel()
        runningTasks.removeValue(forKey: id)
        updateDebateStatus(debateId: id, status: .cancelled)
        activeDebates.removeAll { $0.id == id }
        roundManagers.removeValue(forKey: id)
    }
    
    func spectateDebate(id: UUID) {
        if let index = activeDebates.firstIndex(where: { $0.id == id }) {
            activeDebates[index].spectators += 1
        }
    }
    
    func leaveDebate(id: UUID) {
        if let index = activeDebates.firstIndex(where: { $0.id == id }) {
            activeDebates[index].spectators = max(0, activeDebates[index].spectators - 1)
        }
    }
    
    // MARK: - Helpers
    
    private func updateDebateStatus(debateId: UUID, status: RunningDebateStatus) {
        if let index = activeDebates.firstIndex(where: { $0.id == debateId }) {
            activeDebates[index].status = status
        }
    }
    
    private func updateCurrentRound(debateId: UUID, round: Int) {
        if let index = activeDebates.firstIndex(where: { $0.id == debateId }) {
            activeDebates[index].currentRound = round
        }
    }
    
    // MARK: - Get Debates
    
    func getDebate(id: UUID) -> RunningDebate? {
        activeDebates.first { $0.id == id }
    }
    
    func getActiveDebates() -> [RunningDebate] {
        activeDebates.filter { $0.status == .active }
    }
    
    func getPendingDebates() -> [RunningDebate] {
        activeDebates.filter { $0.status == .pending }
    }
    
    func getCompletedDebates() -> [RunningDebate] {
        activeDebates.filter { $0.status == .completed }
    }
    
    var totalActiveDebates: Int {
        activeDebates.filter { $0.status == .active }.count
    }
    
    var totalSpectators: Int {
        activeDebates.reduce(0) { $0 + $1.spectators }
    }
    
    var totalCostToday: Double {
        // Calculate from database
        0 // Simplified for now
    }
}

// MARK: - Errors

enum DebateEngineError: Error, LocalizedError {
    case agentNotFound
    case agentInactive
    case debateNotFound
    case debateAlreadyRunning
    case invalidRound
    case modelRouterError(Error)
    
    var errorDescription: String? {
        switch self {
        case .agentNotFound:
            return "One or both agents not found in registry"
        case .agentInactive:
            return "One or both agents are currently inactive"
        case .debateNotFound:
            return "Debate not found"
        case .debateAlreadyRunning:
            return "Debate is already running"
        case .invalidRound:
            return "Invalid round number"
        case .modelRouterError(let error):
            return "AI model error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Debate Outcome

struct DebateOutcome {
    let winner: AgentProfile?
    let winningSide: DebateSide?
    let scores: (affirmative: Double, negative: Double)
}
