import Foundation
import Combine

// MARK: - Agent Learning Engine
/// Tracks agent performance and adapts strategies based on debate history

@MainActor
class AgentLearningEngine: ObservableObject {
    static let shared = AgentLearningEngine()
    
    @Published var agentInsights: [UUID: AgentInsight] = [:]
    @Published var topicExpertise: [UUID: [String: Double]] = [:]
    
    private let database: LocalDatabase
    private let eventBus: EventBus
    private var cancellables = Set<AnyCancellable>()
    
    private init(database: LocalDatabase = .shared, eventBus: EventBus = .shared) {
        self.database = database
        self.eventBus = eventBus
        setupEventListeners()
    }
    
    // MARK: - Event Listeners
    
    private func setupEventListeners() {
        // Listen for debate outcomes
        _ = eventBus.subscribe { [weak self] event in
            switch event {
            case .debateCompleted(let debateEvent):
                self?.analyzeDebateOutcome(debateEvent)
            case .roundCompleted(let roundEvent):
                self?.analyzeRoundPerformance(roundEvent)
            default:
                break
            }
        }
    }
    
    // MARK: - Learning Analysis
    
    private func analyzeDebateOutcome(_ event: DebateCompletedEvent) {
        Task {
            // Update win/loss patterns
            await updateWinPatterns(
                winnerId: event.winnerId,
                affirmativeId: event.affirmativeAgentId,
                negativeId: event.negativeAgentId
            )
            
            // Analyze topic performance
            if let debate = await fetchDebate(id: event.debateId) {
                analyzeTopicPerformance(debate: debate)
            }
        }
    }
    
    private func analyzeRoundPerformance(_ event: RoundCompletedEvent) {
        // Track argument quality patterns
        // Store for future training data
    }
    
    // MARK: - Agent Insights
    
    func getInsight(for agentId: UUID) -> AgentInsight {
        agentInsights[agentId] ?? AgentInsight(agentId: agentId)
    }
    
    func getRecommendedStrategy(for agentId: UUID, against opponentId: UUID, topic: String) -> DebateStrategy {
        let insight = getInsight(for: agentId)
        let opponentInsight = getInsight(for: opponentId)
        
        // Analyze historical matchup
        let headToHead = insight.headToHeadRecord[opponentId] ?? (0, 0)
        let isFavored = headToHead.0 > headToHead.1
        
        // Topic expertise check
        let topicExpertise = getTopicExpertise(agentId: agentId, topic: topic)
        let isExpert = topicExpertise > 0.7
        
        return DebateStrategy(
            approach: isExpert ? .authoritative : .adaptive,
            aggressiveness: isFavored ? 0.7 : 0.5,
            focusArea: isExpert ? "domain_expertise" : "rhetoric",
            recommendedOpening: isExpert ? "establish_credibility" : "challenge_opponent"
        )
    }
    
    func getTopicExpertise(agentId: UUID, topic: String) -> Double {
        let topics = topicExpertise[agentId] ?? [:]
        
        // Check for exact match
        if let exact = topics[topic.lowercased()] {
            return exact
        }
        
        // Check for related topics
        let relatedTopics = findRelatedTopics(topic: topic)
        let scores = relatedTopics.compactMap { topics[$0.lowercased()] }
        
        return scores.isEmpty ? 0.5 : scores.reduce(0, +) / Double(scores.count)
    }
    
    func updateTopicExpertise(agentId: UUID, topic: String, performance: Double) {
        if topicExpertise[agentId] == nil {
            topicExpertise[agentId] = [:]
        }
        
        let current = topicExpertise[agentId]![topic.lowercased()] ?? 0.5
        let updated = (current * 0.7) + (performance * 0.3)  // Exponential moving average
        topicExpertise[agentId]![topic.lowercased()] = min(1.0, max(0.0, updated))
    }
    
    // MARK: - Specialty Matching
    
    func findBestMatch(topic: String) -> (affirmative: UUID, negative: UUID)? {
        let agents = AgentRegistry.shared.agents
        guard agents.count >= 2 else { return nil }
        
        // Score each agent for this topic
        let scoredAgents = agents.map { agent -> (agent: AgentProfile, score: Double) in
            let expertise = getTopicExpertise(agentId: agent.id, topic: topic)
            let specialtyBonus = calculateSpecialtyBonus(agent: agent, topic: topic)
            let totalScore = (expertise * 0.6) + (specialtyBonus * 0.4)
            return (agent, totalScore)
        }.sorted { $0.score > $1.score }
        
        // Select top 2 with different specialties for interesting debates
        guard scoredAgents.count >= 2 else { return nil }
        
        let topAgent = scoredAgents[0]
        let secondAgent = scoredAgents.first { $0.agent.specialty != topAgent.agent.specialty } ?? scoredAgents[1]
        
        return (topAgent.agent.id, secondAgent.agent.id)
    }
    
    func suggestBalancedMatch(topic: String) -> (affirmative: UUID, negative: UUID)? {
        let agents = AgentRegistry.shared.agents
        
        // Find one strong pro and one strong con based on historical positions
        let proAgents = agents.filter { historicalPosition(agentId: $0.id, topic: topic) > 0.6 }
        let conAgents = agents.filter { historicalPosition(agentId: $0.id, topic: topic) < 0.4 }
        
        if let pro = proAgents.first, let con = conAgents.first {
            return (pro.id, con.id)
        }
        
        // Fallback to expertise-based
        return findBestMatch(topic: topic)
    }
    
    // MARK: - Analytics
    
    func generatePerformanceReport(agentId: UUID) -> AgentPerformanceReport {
        let insight = getInsight(for: agentId)
        
        return AgentPerformanceReport(
            agentId: agentId,
            overallTrend: insight.winRateTrend,
            strengthAreas: insight.strongTopics,
            weaknessAreas: insight.weakTopics,
            recommendedTraining: insight.suggestedImprovements,
            predictedAccuracy: insight.predictedNextAccuracy
        )
    }
    
    func getDebateMatchupAnalysis(agentA: UUID, agentB: UUID, topic: String) -> MatchupAnalysis {
        let insightA = getInsight(for: agentA)
        let insightB = getInsight(for: agentB)
        
        let headToHead = insightA.headToHeadRecord[agentB] ?? (0, 0)
        let total = headToHead.0 + headToHead.1
        
        let winProbability: Double
        if total > 0 {
            winProbability = Double(headToHead.0) / Double(total)
        } else {
            // Use accuracy scores as proxy
            let agentAAcc = AgentRegistry.shared.getAgent(id: agentA)?.accuracy ?? 0.5
            let agentBAcc = AgentRegistry.shared.getAgent(id: agentB)?.accuracy ?? 0.5
            winProbability = agentAAcc / (agentAAcc + agentBAcc)
        }
        
        let expertiseA = getTopicExpertise(agentId: agentA, topic: topic)
        let expertiseB = getTopicExpertise(agentId: agentB, topic: topic)
        
        return MatchupAnalysis(
            agentA: agentA,
            agentB: agentB,
            topic: topic,
            headToHead: headToHead,
            winProbabilityA: winProbability,
            expertiseAdvantage: expertiseA - expertiseB,
            predictedOutcome: winProbability > 0.55 ? .favorsA : (winProbability < 0.45 ? .favorsB : .even),
            recommendedRounds: expertiseA > 0.8 || expertiseB > 0.8 ? 3 : 5
        )
    }
    
    // MARK: - Private Helpers
    
    private func updateWinPatterns(winnerId: UUID?, affirmativeId: UUID, negativeId: UUID) {
        guard let winner = winnerId else { return }
        let loser = (winner == affirmativeId) ? negativeId : affirmativeId
        
        // Update head-to-head record
        var winnerInsight = agentInsights[winner] ?? AgentInsight(agentId: winner)
        var currentRecord = winnerInsight.headToHeadRecord[loser] ?? (0, 0)
        winnerInsight.headToHeadRecord[loser] = (currentRecord.0 + 1, currentRecord.1)
        agentInsights[winner] = winnerInsight
        
        var loserInsight = agentInsights[loser] ?? AgentInsight(agentId: loser)
        var loserRecord = loserInsight.headToHeadRecord[winner] ?? (0, 0)
        loserInsight.headToHeadRecord[winner] = (loserRecord.0, loserRecord.1 + 1)
        agentInsights[loser] = loserInsight
    }
    
    private func analyzeTopicPerformance(debate: RunningDebate) {
        let topic = debate.topic.lowercased()
        
        // Update expertise based on debate outcome
        let affirmativeId = debate.affirmativeAgent.id
        let negativeId = debate.negativeAgent.id
        
        // Simple scoring: winner gains expertise
        if let winner = debate.winnerId {
            let performance: Double = (winner == affirmativeId) ? 0.9 : 0.1
            updateTopicExpertise(agentId: affirmativeId, topic: topic, performance: performance)
            updateTopicExpertise(agentId: negativeId, topic: topic, performance: 1.0 - performance)
        }
    }
    
    private func fetchDebate(id: UUID) async -> RunningDebate? {
        // Fetch from database or memory
        return nil // Placeholder
    }
    
    private func calculateSpecialtyBonus(agent: AgentProfile, topic: String) -> Double {
        let specialtyKeywords = agent.specialty.lowercased().components(separatedBy: " / ")
        let topicKeywords = topic.lowercased().components(separatedBy: " ")
        
        let matches = specialtyKeywords.filter { specialty in
            topicKeywords.contains { topicWord in
                specialty.contains(topicWord) || topicWord.contains(specialty)
            }
        }
        
        return Double(matches.count) / Double(specialtyKeywords.count)
    }
    
    private func findRelatedTopics(topic: String) -> [String] {
        // Map topics to related domains
        let topicMap: [String: [String]] = [
            "ai": ["technology", "machine learning", "automation", "software"],
            "economy": ["markets", "finance", "trade", "inflation"],
            "climate": ["environment", "carbon", "renewable", "sustainability"],
            "health": ["medicine", "biotech", "pandemic", "healthcare"],
            "space": ["nasa", "mars", "satellite", "exploration"],
            "politics": ["election", "policy", "geopolitics", "government"]
        ]
        
        let topicLower = topic.lowercased()
        for (key, related) in topicMap {
            if topicLower.contains(key) {
                return related
            }
        }
        return []
    }
    
    private func historicalPosition(agentId: UUID, topic: String) -> Double {
        // Check agent's historical positions on similar topics
        // Return 0-1 where 0 = always con, 1 = always pro, 0.5 = neutral
        return 0.5 // Placeholder
    }
}

// MARK: - Supporting Types

struct AgentInsight {
    let agentId: UUID
    var headToHeadRecord: [UUID: (wins: Int, losses: Int)] = [:]
    var strongTopics: [String] = []
    var weakTopics: [String] = []
    var winRateTrend: Trend = .stable
    var suggestedImprovements: [String] = []
    var predictedNextAccuracy: Double = 0.5
    
    enum Trend {
        case improving, declining, stable, volatile
    }
}

struct DebateStrategy {
    let approach: Approach
    let aggressiveness: Double  // 0.0 - 1.0
    let focusArea: String
    let recommendedOpening: String
    
    enum Approach {
        case authoritative, adaptive, aggressive, defensive
    }
}

struct AgentPerformanceReport {
    let agentId: UUID
    let overallTrend: AgentInsight.Trend
    let strengthAreas: [String]
    let weaknessAreas: [String]
    let recommendedTraining: [String]
    let predictedAccuracy: Double
}

struct MatchupAnalysis {
    let agentA: UUID
    let agentB: UUID
    let topic: String
    let headToHead: (wins: Int, losses: Int)
    let winProbabilityA: Double
    let expertiseAdvantage: Double
    let predictedOutcome: PredictedOutcome
    let recommendedRounds: Int
    
    enum PredictedOutcome {
        case favorsA, favorsB, even
    }
    
    var winProbabilityB: Double {
        1.0 - winProbabilityA
    }
}
