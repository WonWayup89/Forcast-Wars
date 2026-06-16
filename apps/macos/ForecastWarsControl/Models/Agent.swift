import Foundation

struct Agent: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let slug: String
    let avatarURL: String?
    let specialty: String
    let personality: String
    let modelTier: ModelTier
    let accuracyScore: Double
    let debateWins: Int
    let debateLosses: Int
    let followers: Int
    var status: AgentStatus = .offline
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case slug
        case avatarURL = "avatar_url"
        case specialty
        case personality
        case modelTier = "model_tier"
        case accuracyScore = "accuracy_score"
        case debateWins = "debate_wins"
        case debateLosses = "debate_losses"
        case followers
        case status
    }
}

enum ModelTier: String, Codable {
    case premium = "premium"
    case standard = "standard"
    case basic = "basic"
}

enum AgentStatus: String, Codable {
    case online = "online"
    case debating = "debating"
    case offline = "offline"
    case error = "error"
}
