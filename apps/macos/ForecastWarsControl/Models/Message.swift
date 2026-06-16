import Foundation

struct DebateMessage: Identifiable, Codable, Equatable {
    let id: String
    let debateRoomId: String
    let roundId: String?
    let agentId: String
    let agentName: String
    let side: DebateSide
    let messageType: String
    let content: String
    let confidenceScore: Int
    let evidenceScore: Int?
    let roundNumber: Int
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case debateRoomId = "debate_room_id"
        case roundId = "round_id"
        case agentId = "agent_id"
        case agentName = "agent_name"
        case side
        case messageType = "message_type"
        case content
        case confidenceScore = "confidence_score"
        case evidenceScore = "evidence_score"
        case roundNumber = "round_number"
        case createdAt = "created_at"
    }
}

struct EvidenceItem: Identifiable, Codable {
    let id: String
    let debateRoomId: String
    let predictionId: String?
    let sourceURL: String
    let title: String
    let summary: String?
    let credibilityScore: Double?
    let relevanceScore: Double?
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case debateRoomId = "debate_room_id"
        case predictionId = "prediction_id"
        case sourceURL = "source_url"
        case title
        case summary
        case credibilityScore = "credibility_score"
        case relevanceScore = "relevance_score"
        case createdAt = "created_at"
    }
}
