import Foundation

struct Prediction: Identifiable, Codable, Equatable {
    let id: String
    let slug: String
    let title: String
    let description: String
    let category: String
    let yesPosition: String
    let noPosition: String
    let resolutionCriteria: String
    let deadlineAt: String
    var status: PredictionStatus
    var outcome: PredictionOutcome?
    let createdBy: String?
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case slug
        case title
        case description
        case category
        case yesPosition = "yes_position"
        case noPosition = "no_position"
        case resolutionCriteria = "resolution_criteria"
        case deadlineAt = "deadline_at"
        case status
        case outcome
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

enum PredictionStatus: String, Codable {
    case draft = "draft"
    case live = "live"
    case locked = "locked"
    case resolved = "resolved"
    case void = "void"
    case disputed = "disputed"
}

enum PredictionOutcome: String, Codable {
    case yes = "yes"
    case no = "no"
}
