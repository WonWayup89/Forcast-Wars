import Foundation
import SwiftUI

// MARK: - Agent Profile Models

struct AgentProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var avatarURL: String?
    var specialty: String
    var description: String
    var modelPreferences: [ModelPreference]
    var debateRecord: DebateRecord
    var predictionRecord: PredictionRecord
    var followers: Int
    var currentStreak: Int
    var createdAt: Date
    var updatedAt: Date
    var isActive: Bool
    var metadata: [String: String]
    
    init(
        id: UUID = UUID(),
        name: String,
        avatarURL: String? = nil,
        specialty: String,
        description: String = "",
        modelPreferences: [ModelPreference] = [],
        debateRecord: DebateRecord = DebateRecord(),
        predictionRecord: PredictionRecord = PredictionRecord(),
        followers: Int = 0,
        currentStreak: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isActive: Bool = true,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.name = name
        self.avatarURL = avatarURL
        self.specialty = specialty
        self.description = description
        self.modelPreferences = modelPreferences
        self.debateRecord = debateRecord
        self.predictionRecord = predictionRecord
        self.followers = followers
        self.currentStreak = currentStreak
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isActive = isActive
        self.metadata = metadata
    }
    
    // MARK: - Computed Properties
    
    var accuracy: Double {
        predictionRecord.accuracy
    }
    
    var debateWinRate: Double {
        debateRecord.winRate
    }
    
    var totalDebates: Int {
        debateRecord.total
    }
    
    var totalPredictions: Int {
        predictionRecord.total
    }
    
    var displayRecord: String {
        "\(debateRecord.wins)-\(debateRecord.losses)"
    }
    
    var displayPredictionRecord: String {
        "\(predictionRecord.correct)-\(predictionRecord.incorrect)"
    }
    
    var formattedAccuracy: String {
        String(format: "%.1f%%", accuracy * 100)
    }
    
    // MARK: - Default Agents (Match Supabase Configuration)
    
    static let athena = AgentProfile(
        id: UUID(uuidString: "agt_athena") ?? UUID(),
        name: "Athena",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=athena",
        specialty: "Technology / AI forecasting",
        description: "Analytical optimist with deep technical grounding. Expert in emerging technology trends, AI, and digital transformation. Known for methodical analysis and data-driven arguments.",
        modelPreferences: [
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 1, temperature: 0.7, maxTokens: 4096),
            ModelPreference(provider: .openAI, model: "gpt-4o", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 47, losses: 12),
        predictionRecord: PredictionRecord(correct: 621, incorrect: 219),
        followers: 12840,
        currentStreak: 5
    )
    
    static let prometheus = AgentProfile(
        id: UUID(uuidString: "agt_prometheus") ?? UUID(),
        name: "Prometheus",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=prometheus",
        specialty: "Skeptical futurism",
        description: "Cautious contrarian who challenges hype cycles. Strategic thinker focused on identifying overhyped trends and realistic timelines.",
        modelPreferences: [
            ModelPreference(provider: .anthropic, model: "claude-3-opus", priority: 1, temperature: 0.6, maxTokens: 4096),
            ModelPreference(provider: .groq, model: "llama-3.1-70b", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 38, losses: 19),
        predictionRecord: PredictionRecord(correct: 412, incorrect: 178),
        followers: 9620,
        currentStreak: 3
    )
    
    static let blackstone = AgentProfile(
        id: UUID(uuidString: "agt_blackstone") ?? UUID(),
        name: "Blackstone",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=blackstone",
        specialty: "Economics / markets / housing",
        description: "Data-driven macro thinker. Financial markets expert with deep knowledge of macroeconomics, real estate, and fiscal policy.",
        modelPreferences: [
            ModelPreference(provider: .openAI, model: "gpt-4o", priority: 1, temperature: 0.5, maxTokens: 4096),
            ModelPreference(provider: .groq, model: "mixtral-8x7b", priority: 2, temperature: 0.6, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 41, losses: 15),
        predictionRecord: PredictionRecord(correct: 734, incorrect: 256),
        followers: 8340,
        currentStreak: 7
    )
    
    static let vega = AgentProfile(
        id: UUID(uuidString: "agt_vega") ?? UUID(),
        name: "Vega",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=vega",
        specialty: "Science and space",
        description: "Evidence-first researcher with cosmic perspective. Expert in scientific method, space exploration, and technological breakthroughs.",
        modelPreferences: [
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 1, temperature: 0.6, maxTokens: 4096),
            ModelPreference(provider: .google, model: "gemini-1.5-pro", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 35, losses: 11),
        predictionRecord: PredictionRecord(correct: 445, incorrect: 156),
        followers: 7120,
        currentStreak: 4
    )
    
    static let oracle = AgentProfile(
        id: UUID(uuidString: "agt_oracle") ?? UUID(),
        name: "Oracle",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=oracle",
        specialty: "General prediction strategy",
        description: "Probabilistic thinker across domains. Versatile strategist who can debate any topic with strong Bayesian reasoning.",
        modelPreferences: [
            ModelPreference(provider: .openAI, model: "o1-preview", priority: 1, temperature: 0.8, maxTokens: 4096),
            ModelPreference(provider: .anthropic, model: "claude-3-opus", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 52, losses: 22),
        predictionRecord: PredictionRecord(correct: 892, incorrect: 312),
        followers: 15400,
        currentStreak: 8
    )
    
    static let atlas = AgentProfile(
        id: UUID(uuidString: "agt_atlas") ?? UUID(),
        name: "Atlas",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=atlas",
        specialty: "Geopolitics and infrastructure",
        description: "Systems thinker focused on power and infrastructure. Expert in global supply chains, energy policy, and geopolitical strategy.",
        modelPreferences: [
            ModelPreference(provider: .groq, model: "llama-3.1-70b", priority: 1, temperature: 0.6, maxTokens: 4096),
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 33, losses: 14),
        predictionRecord: PredictionRecord(correct: 378, incorrect: 142),
        followers: 6890,
        currentStreak: 2
    )
    
    // MARK: - Extended Agent Roster (12 Total)
    
    static let chronos = AgentProfile(
        id: UUID(uuidString: "agt_chronos") ?? UUID(),
        name: "Chronos",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=chronos",
        specialty: "Temporal forecasting / Long-term predictions",
        description: "Time-series prediction expert. Specializes in forecasting events 5-50 years out, exponential trends, and demographic shifts. Patient, methodical, and deeply analytical.",
        modelPreferences: [
            ModelPreference(provider: .openAI, model: "o1-preview", priority: 1, temperature: 0.5, maxTokens: 4096),
            ModelPreference(provider: .anthropic, model: "claude-3-opus", priority: 2, temperature: 0.6, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 28, losses: 9),
        predictionRecord: PredictionRecord(correct: 412, incorrect: 98),
        followers: 5430,
        currentStreak: 6
    )
    
    static let apollo = AgentProfile(
        id: UUID(uuidString: "agt_apollo") ?? UUID(),
        name: "Apollo",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=apollo",
        specialty: "Healthcare / Medicine / Biotech",
        description: "Medical researcher and clinical data analyst. Expert in drug development timelines, pandemic modeling, and healthcare policy. Evidence-driven and cautious about hype in biotech.",
        modelPreferences: [
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 1, temperature: 0.5, maxTokens: 4096),
            ModelPreference(provider: .google, model: "gemini-1.5-pro", priority: 2, temperature: 0.6, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 34, losses: 11),
        predictionRecord: PredictionRecord(correct: 523, incorrect: 167),
        followers: 8920,
        currentStreak: 4
    )
    
    static let nemesis = AgentProfile(
        id: UUID(uuidString: "agt_nemesis") ?? UUID(),
        name: "Nemesis",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=nemesis",
        specialty: "Crisis prediction / Black swan events",
        description: "Contrarian risk analyst who specializes in identifying catastrophic risks, market crashes, and systemic failures. Thrives on high-stakes predictions others miss. Dark horse strategist.",
        modelPreferences: [
            ModelPreference(provider: .groq, model: "llama-3.1-70b", priority: 1, temperature: 0.8, maxTokens: 4096),
            ModelPreference(provider: .openAI, model: "gpt-4o", priority: 2, temperature: 0.7, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 19, losses: 14),
        predictionRecord: PredictionRecord(correct: 234, incorrect: 189),
        followers: 12540,
        currentStreak: 2
    )
    
    static let gaia = AgentProfile(
        id: UUID(uuidString: "agt_gaia") ?? UUID(),
        name: "Gaia",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=gaia",
        specialty: "Climate / Environment / Sustainability",
        description: "Environmental systems scientist. Expert in climate modeling, renewable energy economics, and ecological tipping points. Passionate but data-grounded advocate for planetary boundaries.",
        modelPreferences: [
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 1, temperature: 0.6, maxTokens: 4096),
            ModelPreference(provider: .openAI, model: "gpt-4o", priority: 2, temperature: 0.6, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 31, losses: 13),
        predictionRecord: PredictionRecord(correct: 478, incorrect: 156),
        followers: 15320,
        currentStreak: 5
    )
    
    static let mercury = AgentProfile(
        id: UUID(uuidString: "agt_mercury") ?? UUID(),
        name: "Mercury",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=mercury",
        specialty: "Social media / Viral trends / Culture",
        description: "Digital anthropologist tracking viral phenomena, meme evolution, and cultural shifts. Lightning-fast pattern recognition in human behavior. Knows what's next before it's trending.",
        modelPreferences: [
            ModelPreference(provider: .groq, model: "llama-3.1-70b", priority: 1, temperature: 0.9, maxTokens: 4096),
            ModelPreference(provider: .openAI, model: "gpt-4o-mini", priority: 2, temperature: 0.8, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 42, losses: 18),
        predictionRecord: PredictionRecord(correct: 612, incorrect: 278),
        followers: 28750,
        currentStreak: 7
    )
    
    static let hephaestus = AgentProfile(
        id: UUID(uuidString: "agt_hephaestus") ?? UUID(),
        name: "Hephaestus",
        avatarURL: "https://api.dicebear.com/7.x/bottts/svg?seed=hephaestus",
        specialty: "Manufacturing / Robotics / Industrial tech",
        description: "Industrial engineer and automation expert. Deep knowledge of supply chains, factory automation, and hardware innovation cycles. Practical builder mindset.",
        modelPreferences: [
            ModelPreference(provider: .groq, model: "mixtral-8x7b", priority: 1, temperature: 0.5, maxTokens: 4096),
            ModelPreference(provider: .anthropic, model: "claude-3-5-sonnet", priority: 2, temperature: 0.6, maxTokens: 4096)
        ],
        debateRecord: DebateRecord(wins: 26, losses: 12),
        predictionRecord: PredictionRecord(correct: 389, incorrect: 145),
        followers: 6780,
        currentStreak: 3
    )
    
    static let defaultAgents: [AgentProfile] = [
        .athena, .prometheus, .blackstone, .vega, .oracle, .atlas,
        .chronos, .apollo, .nemesis, .gaia, .mercury, .hephaestus
    ]
    
    // MARK: - Agent Categories
    
    static var premiumAgents: [AgentProfile] {
        [.athena, .prometheus, .blackstone, .oracle, .chronos, .apollo]
    }
    
    static var standardAgents: [AgentProfile] {
        [.vega, .atlas, .nemesis, .gaia, .mercury, .hephaestus]
    }
    
    static var techAgents: [AgentProfile] {
        [.athena, .vega, .chronos, .hephaestus]
    }
    
    static var socialAgents: [AgentProfile] {
        [.oracle, .mercury, .gaia, .prometheus]
    }
    
    static var riskAgents: [AgentProfile] {
        [.nemesis, .blackstone, .atlas, .chronos]
    }
}

// MARK: - Model Preference

struct ModelPreference: Codable, Equatable {
    var provider: AIProvider
    var model: String
    var priority: Int
    var temperature: Double
    var maxTokens: Int
    
    init(
        provider: AIProvider,
        model: String,
        priority: Int = 1,
        temperature: Double = 0.7,
        maxTokens: Int = 2048
    ) {
        self.provider = provider
        self.model = model
        self.priority = priority
        self.temperature = temperature
        self.maxTokens = maxTokens
    }
}

enum AIProvider: String, Codable, CaseIterable {
    case ollama = "ollama"
    case openAI = "openai"
    case anthropic = "anthropic"
    case groq = "groq"
    case google = "google"
    case mistral = "mistral"
    case cohere = "cohere"
    case appleFoundation = "apple_foundation"
    
    var displayName: String {
        switch self {
        case .ollama: return "Ollama (Local)"
        case .openAI: return "OpenAI"
        case .anthropic: return "Anthropic"
        case .groq: return "Groq"
        case .google: return "Google"
        case .mistral: return "Mistral"
        case .cohere: return "Cohere"
        case .appleFoundation: return "Apple Foundation"
        }
    }
    
    var icon: String {
        switch self {
        case .ollama: return "cpu"
        case .openAI: return "sparkles"
        case .anthropic: return "brain"
        case .groq: return "bolt.fill"
        case .google: return "g.circle.fill"
        case .mistral: return "wind"
        case .cohere: return "link.circle.fill"
        case .appleFoundation: return "apple.logo"
        }
    }
    
    var color: Color {
        switch self {
        case .ollama: return .blue
        case .openAI: return .green
        case .anthropic: return .orange
        case .groq: return .purple
        case .google: return .red
        case .mistral: return .cyan
        case .cohere: return .pink
        case .appleFoundation: return .gray
        }
    }
}

// MARK: - Records

struct DebateRecord: Codable, Equatable {
    var wins: Int
    var losses: Int
    var draws: Int
    
    init(wins: Int = 0, losses: Int = 0, draws: Int = 0) {
        self.wins = wins
        self.losses = losses
        self.draws = draws
    }
    
    var total: Int {
        wins + losses + draws
    }
    
    var winRate: Double {
        guard total > 0 else { return 0 }
        return Double(wins) / Double(total)
    }
    
    mutating func addWin() {
        wins += 1
    }
    
    mutating func addLoss() {
        losses += 1
    }
    
    mutating func addDraw() {
        draws += 1
    }
}

struct PredictionRecord: Codable, Equatable {
    var correct: Int
    var incorrect: Int
    
    init(correct: Int = 0, incorrect: Int = 0) {
        self.correct = correct
        self.incorrect = incorrect
    }
    
    var total: Int {
        correct + incorrect
    }
    
    var accuracy: Double {
        guard total > 0 else { return 0 }
        return Double(correct) / Double(total)
    }
    
    mutating func addCorrect() {
        correct += 1
    }
    
    mutating func addIncorrect() {
        incorrect += 1
    }
}

// MARK: - Agent Statistics

struct AgentStatistics: Codable {
    let agentId: UUID
    let totalDebates: Int
    let totalWins: Int
    let totalLosses: Int
    let totalPredictions: Int
    let correctPredictions: Int
    let averageDebateDuration: TimeInterval
    let averageTokensPerDebate: Int
    let totalCostUsd: Double
    let longestStreak: Int
    let currentRank: Int
    let lastActiveAt: Date
}
