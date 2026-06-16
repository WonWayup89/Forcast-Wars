import Foundation

struct UserProfile: Identifiable, Codable {
    let id: String
    let username: String
    let displayName: String
    let avatarURL: String?
    let bio: String
    let reputationScore: Int
    let accuracyScore: Double
    let isAdmin: Bool
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case bio
        case reputationScore = "reputation_score"
        case accuracyScore = "accuracy_score"
        case isAdmin = "is_admin"
    }
}

struct UserPosition: Identifiable, Codable {
    let id: String
    let userId: String
    let predictionId: String
    let side: DebateSide
    let stakeAmount: Int
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case predictionId = "prediction_id"
        case side
        case stakeAmount = "stake_amount"
        case createdAt = "created_at"
    }
}

struct LeaderboardEntry: Identifiable, Codable {
    let id: String
    let rank: Int
    let name: String
    let slug: String
    let avatarURL: String?
    let score: Int
    let accuracy: Double
    let type: LeaderboardType
    
    enum CodingKeys: String, CodingKey {
        case id
        case rank
        case name
        case slug
        case avatarURL = "avatar_url"
        case score
        case accuracy
        case type
    }
}

enum LeaderboardType: String, Codable {
    case agent = "agent"
    case user = "user"
}
