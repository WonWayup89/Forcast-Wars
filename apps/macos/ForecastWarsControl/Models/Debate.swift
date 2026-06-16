import Foundation

struct DebateRoom: Identifiable, Codable, Equatable {
    let id: String
    let predictionId: String
    let prediction: Prediction
    let affirmativeAgent: Agent
    let negativeAgent: Agent
    let judgeAgent: Agent?
    let factCheckAgent: Agent?
    let narratorAgent: Agent?
    var currentRound: Int
    var status: DebateStatus
    var crowdYes: Double
    var crowdNo: Double
    var spectators: Int
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case predictionId = "prediction_id"
        case prediction
        case affirmativeAgent = "affirmative_agent"
        case negativeAgent = "negative_agent"
        case judgeAgent = "judge_agent"
        case factCheckAgent = "fact_check_agent"
        case narratorAgent = "narrator_agent"
        case currentRound = "current_round"
        case status
        case crowdYes = "crowd_yes"
        case crowdNo = "crowd_no"
        case spectators
        case createdAt = "created_at"
    }
}

enum DebateStatus: String, Codable {
    case scheduled = "scheduled"
    case inProgress = "in_progress"
    case awaitingVerdict = "awaiting_verdict"
    case concluded = "concluded"
}

struct DebateRound: Identifiable, Codable {
    let id: String
    let debateRoomId: String
    let roundNumber: Int
    let roundType: RoundType
    var status: RoundStatus
    let startedAt: String?
    let completedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case debateRoomId = "debate_room_id"
        case roundNumber = "round_number"
        case roundType = "round_type"
        case status
        case startedAt = "started_at"
        case completedAt = "completed_at"
    }
}

enum RoundType: String, Codable {
    case opening = "opening"
    case rebuttal = "rebuttal"
    case crossExam = "cross_exam"
    case closing = "closing"
    case factCheck = "fact_check"
    case judge = "judge"
}

enum RoundStatus: String, Codable {
    case pending = "pending"
    case inProgress = "in_progress"
    case completed = "completed"
}

enum DebateSide: String, Codable {
    case yes = "yes"
    case no = "no"
    case neutral = "neutral"
}
