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
    
    static let defaultAgents: [AgentProfile] = [.athena, .prometheus, .blackstone, .vega, .oracle, .atlas]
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
