import Foundation
import SwiftUI

// MARK: - NEX (Neural Execution Xystem) Goals & Governance

/// Represents a high-level strategic goal assigned to agents or constellations
struct NEXGoal: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    var description: String
    var objective: String
    var status: GoalStatus
    var priority: GoalPriority
    var riskClass: RiskClass
    var budgetUsd: Double
    var budgetUsedUsd: Double
    var progress: Double // 0.0 to 1.0
    var assignedAgentIds: [String]
    var assignedConstellation: String?
    var createdAt: Date
    var startedAt: Date?
    var completedAt: Date?
    var estimatedCompletionAt: Date?
    var parentGoalId: String? // For hierarchical goals
    var childGoalIds: [String]
    var metrics: GoalMetrics
    var governance: GovernanceSettings
    
    enum CodingKeys: String, CodingKey {
        case id, title, description, objective, status, priority
        case riskClass = "risk_class"
        case budgetUsd = "budget_usd"
        case budgetUsedUsd = "budget_used_usd"
        case progress
        case assignedAgentIds = "assigned_agent_ids"
        case assignedConstellation = "assigned_constellation"
        case createdAt = "created_at"
        case startedAt = "started_at"
        case completedAt = "completed_at"
        case estimatedCompletionAt = "estimated_completion_at"
        case parentGoalId = "parent_goal_id"
        case childGoalIds = "child_goal_ids"
        case metrics, governance
    }
}

// MARK: - Goal Status

enum GoalStatus: String, Codable {
    case draft = "draft"
    case pendingApproval = "pending_approval"
    case approved = "approved"
    case active = "active"
    case paused = "paused"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
    
    var displayName: String {
        switch self {
        case .draft: return "Draft"
        case .pendingApproval: return "Pending Approval"
        case .approved: return "Approved"
        case .active: return "Active"
        case .paused: return "Paused"
        case .completed: return "Completed"
        case .failed: return "Failed"
        case .cancelled: return "Cancelled"
        }
    }
    
    var color: Color {
        switch self {
        case .draft: return .gray
        case .pendingApproval: return .yellow
        case .approved: return .blue
        case .active: return .green
        case .paused: return .orange
        case .completed: return .cyan
        case .failed: return .red
        case .cancelled: return .gray
        }
    }
    
    var icon: String {
        switch self {
        case .draft: return "doc.text"
        case .pendingApproval: return "clock"
        case .approved: return "checkmark.shield"
        case .active: return "play.fill"
        case .paused: return "pause.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "xmark.octagon"
        case .cancelled: return "xmark.circle"
        }
    }
}

// MARK: - Goal Priority

enum GoalPriority: String, Codable, CaseIterable {
    case critical = "critical"
    case high = "high"
    case medium = "medium"
    case low = "low"
    
    var displayName: String {
        switch self {
        case .critical: return "Critical"
        case .high: return "High"
        case .medium: return "Medium"
        case .low: return "Low"
        }
    }
    
    var color: Color {
        switch self {
        case .critical: return .red
        case .high: return .orange
        case .medium: return .yellow
        case .low: return .blue
        }
    }
    
    var score: Int {
        switch self {
        case .critical: return 100
        case .high: return 75
        case .medium: return 50
        case .low: return 25
        }
    }
}

// MARK: - Risk Class

enum RiskClass: String, Codable {
    case negligible = "negligible"
    case low = "low"
    case moderate = "moderate"
    case high = "high"
    case critical = "critical"
    
    var displayName: String {
        switch self {
        case .negligible: return "Negligible"
        case .low: return "Low"
        case .moderate: return "Moderate"
        case .high: return "High"
        case .critical: return "Critical"
        }
    }
    
    var color: Color {
        switch self {
        case .negligible: return .green
        case .low: return .cyan
        case .moderate: return .yellow
        case .high: return .orange
        case .critical: return .red
        }
    }
    
    var requiresApproval: Bool {
        switch self {
        case .negligible, .low: return false
        case .moderate: return true // Manager approval
        case .high, .critical: return true // Director approval
        }
    }
    
    var maxAutoBudget: Double {
        switch self {
        case .negligible: return 1.0
        case .low: return 10.0
        case .moderate: return 50.0
        case .high: return 100.0
        case .critical: return 0.0 // Must be pre-approved
        }
    }
}

// MARK: - Goal Metrics

struct GoalMetrics: Codable, Equatable {
    var tasksTotal: Int
    var tasksCompleted: Int
    var agentMessages: Int
    var tokensUsed: Int
    var apiCalls: Int
    var timeSpentMinutes: Int
    var efficiencyScore: Double // 0.0 to 100.0
    var qualityScore: Double // 0.0 to 100.0
    var healthScore: Double // 0.0 to 100.0
    
    static let empty = GoalMetrics(
        tasksTotal: 0,
        tasksCompleted: 0,
        agentMessages: 0,
        tokensUsed: 0,
        apiCalls: 0,
        timeSpentMinutes: 0,
        efficiencyScore: 100.0,
        qualityScore: 100.0,
        healthScore: 100.0
    )
    
    var completionPercentage: Double {
        guard tasksTotal > 0 else { return 0.0 }
        return Double(tasksCompleted) / Double(tasksTotal)
    }
}

// MARK: - Governance Settings

struct GovernanceSettings: Codable, Equatable {
    var requiresHumanApproval: Bool
    var requiresKillSwitch: Bool
    var autoPauseOnBudgetWarning: Bool
    var autoPauseOnRiskEscalation: Bool
    var allowedAgentTypes: [String]
    var restrictedTools: [String]
    var auditLevel: AuditLevel
    var approverIds: [String] // Who can approve this goal
    
    static let `default` = GovernanceSettings(
        requiresHumanApproval: false,
        requiresKillSwitch: true,
        autoPauseOnBudgetWarning: true,
        autoPauseOnRiskEscalation: true,
        allowedAgentTypes: ["all"],
        restrictedTools: [],
        auditLevel: .standard,
        approverIds: []
    )
    
    static let highRisk = GovernanceSettings(
        requiresHumanApproval: true,
        requiresKillSwitch: true,
        autoPauseOnBudgetWarning: true,
        autoPauseOnRiskEscalation: true,
        allowedAgentTypes: ["director", "senior"],
        restrictedTools: ["delete", "modify_production"],
        auditLevel: .full,
        approverIds: []
    )
}

enum AuditLevel: String, Codable {
    case minimal = "minimal"
    case standard = "standard"
    case full = "full"
    
    var retentionDays: Int {
        switch self {
        case .minimal: return 7
        case .standard: return 30
        case .full: return 90
        }
    }
}

// MARK: - NEX Task (sub-unit of a goal)

struct NEXTask: Identifiable, Codable, Equatable {
    let id: String
    var goalId: String
    var title: String
    var description: String
    var status: TaskStatus
    var assignedAgentId: String?
    var dependencies: [String] // Task IDs that must complete first
    var estimatedMinutes: Int
    var actualMinutes: Int?
    var createdAt: Date
    var startedAt: Date?
    var completedAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case goalId = "goal_id"
        case title, description, status
        case assignedAgentId = "assigned_agent_id"
        case dependencies
        case estimatedMinutes = "estimated_minutes"
        case actualMinutes = "actual_minutes"
        case createdAt = "created_at"
        case startedAt = "started_at"
        case completedAt = "completed_at"
    }
}

enum TaskStatus: String, Codable {
    case pending = "pending"
    case blocked = "blocked"
    case inProgress = "in_progress"
    case review = "review"
    case completed = "completed"
    case failed = "failed"
    
    var displayName: String {
        switch self {
        case .pending: return "Pending"
        case .blocked: return "Blocked"
        case .inProgress: return "In Progress"
        case .review: return "In Review"
        case .completed: return "Completed"
        case .failed: return "Failed"
        }
    }
}

// MARK: - Approval Request

struct ApprovalRequest: Identifiable, Codable {
    let id: String
    var goalId: String
    var agentId: String
    var action: String
    var summary: String
    var riskClass: RiskClass
    var status: ApprovalStatus
    var requestedAt: Date
    var respondedAt: Date?
    var approverId: String?
    var evidenceRefs: [String]
    
    enum CodingKeys: String, CodingKey {
        case id
        case goalId = "goal_id"
        case agentId = "agent_id"
        case action, summary
        case riskClass = "risk_class"
        case status
        case requestedAt = "requested_at"
        case respondedAt = "responded_at"
        case approverId = "approver_id"
        case evidenceRefs = "evidence_refs"
    }
}

enum ApprovalStatus: String, Codable {
    case pending = "pending"
    case approved = "approved"
    case rejected = "rejected"
    case escalated = "escalated"
    
    var color: Color {
        switch self {
        case .pending: return .yellow
        case .approved: return .green
        case .rejected: return .red
        case .escalated: return .orange
        }
    }
}

// MARK: - NEX System Event

struct NEXSystemEvent: Identifiable, Codable {
    let id: String
    var type: NEXEventType
    var goalId: String?
    var agentId: String?
    var message: String
    var timestamp: Date
    var metadata: [String: String]?
    
    enum CodingKeys: String, CodingKey {
        case id, type
        case goalId = "goal_id"
        case agentId = "agent_id"
        case message, timestamp, metadata
    }
}

enum NEXEventType: String, Codable {
    case goalCreated = "goal.created"
    case goalApproved = "goal.approved"
    case goalStarted = "goal.started"
    case goalPaused = "goal.paused"
    case goalResumed = "goal.resumed"
    case goalCompleted = "goal.completed"
    case goalFailed = "goal.failed"
    case goalCancelled = "goal.cancelled"
    case budgetWarning = "budget.warning"
    case budgetExceeded = "budget.exceeded"
    case riskEscalated = "risk.escalated"
    case approvalRequested = "approval.requested"
    case approvalGranted = "approval.granted"
    case approvalRejected = "approval.rejected"
    case killSwitchActivated = "kill_switch.activated"
    case agentSpawned = "agent.spawned"
    case agentCompleted = "agent.completed"
    case taskCreated = "task.created"
    case taskCompleted = "task.completed"
    case systemHealthCheck = "system.health_check"
}

// MARK: - Goal Templates

enum GoalTemplate: String, CaseIterable {
    case research = "research"
    case debatePrep = "debate_prep"
    case contentCreation = "content_creation"
    case analysis = "analysis"
    case verification = "verification"
    case marketing = "marketing"
    case custom = "custom"
    
    var displayName: String {
        switch self {
        case .research: return "Research Mission"
        case .debatePrep: return "Debate Preparation"
        case .contentCreation: return "Content Creation"
        case .analysis: return "Analysis & Insights"
        case .verification: return "Fact Verification"
        case .marketing: return "Marketing Campaign"
        case .custom: return "Custom Goal"
        }
    }
    
    var defaultBudget: Double {
        switch self {
        case .research: return 50.0
        case .debatePrep: return 30.0
        case .contentCreation: return 25.0
        case .analysis: return 40.0
        case .verification: return 20.0
        case .marketing: return 100.0
        case .custom: return 50.0
        }
    }
    
    var defaultRiskClass: RiskClass {
        switch self {
        case .research, .debatePrep, .contentCreation: return .low
        case .analysis, .verification: return .moderate
        case .marketing: return .low
        case .custom: return .moderate
        }
    }
    
    var suggestedAgents: [String] {
        switch self {
        case .research:
            return ["ResearchAgent", "FactAgent", "AnalystAgent"]
        case .debatePrep:
            return ["Athena", "Prometheus", "FactAgent"]
        case .contentCreation:
            return ["WriterAgent", "EditorAgent", "SEOAgent"]
        case .analysis:
            return ["AnalystAgent", "DataAgent", "JudgeAgent"]
        case .verification:
            return ["FactAgent", "JudgeAgent"]
        case .marketing:
            return ["MarketingAgent", "SocialAgent", "SEOAgent"]
        case .custom:
            return []
        }
    }
}
