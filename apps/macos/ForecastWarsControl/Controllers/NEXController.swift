import Foundation
import Combine

// MARK: - NEX Controller (Neural Execution Xystem)
/// Central controller for goal management, governance, and orchestration

@MainActor
class NEXController: ObservableObject {
    
    // MARK: - Published State
    
    @Published var goals: [NEXGoal] = []
    @Published var tasks: [NEXTask] = []
    @Published var approvalRequests: [ApprovalRequest] = []
    @Published var systemEvents: [NEXSystemEvent] = []
    
    @Published var activeGoalCount: Int = 0
    @Published var completedGoalCount: Int = 0
    @Published var pendingApprovalCount: Int = 0
    @Published var totalBudgetUsed: Double = 0.0
    @Published var totalBudgetAllocated: Double = 0.0
    @Published var systemHealthScore: Double = 100.0
    @Published var averageGoalProgress: Double = 0.0
    
    // MARK: - Dependencies
    
    private let eventBus: EventBus
    private let localDatabase: LocalDatabase
    private var cancellables = Set<AnyCancellable>()
    private var healthCheckTimer: Timer?
    private var budgetMonitorTimer: Timer?
    
    // MARK: - Governance Settings
    
    var globalBudgetLimit: Double = 1000.0
    var globalRiskThreshold: RiskClass = .high
    var autoPauseEnabled: Bool = true
    var killSwitchActive: Bool = false
    
    // MARK: - Initialization
    
    init(eventBus: EventBus = .shared, database: LocalDatabase = .shared) {
        self.eventBus = eventBus
        self.localDatabase = database
        
        setupEventListeners()
        startHealthMonitoring()
        startBudgetMonitoring()
        loadInitialData()
    }
    
    // MARK: - Goal Management
    
    func createGoal(
        title: String,
        description: String,
        objective: String,
        priority: GoalPriority = .medium,
        template: GoalTemplate = .custom,
        assignedConstellation: String? = nil,
        assignedAgentIds: [String] = [],
        parentGoalId: String? = nil
    ) -> NEXGoal {
        let goal = NEXGoal(
            id: "goal_\(UUID().uuidString.prefix(8))",
            title: title,
            description: description,
            objective: objective,
            status: .draft,
            priority: priority,
            riskClass: template.defaultRiskClass,
            budgetUsd: template.defaultBudget,
            budgetUsedUsd: 0.0,
            progress: 0.0,
            assignedAgentIds: assignedAgentIds.isEmpty ? template.suggestedAgents : assignedAgentIds,
            assignedConstellation: assignedConstellation,
            createdAt: Date(),
            startedAt: nil,
            completedAt: nil,
            estimatedCompletionAt: nil,
            parentGoalId: parentGoalId,
            childGoalIds: [],
            metrics: .empty,
            governance: template.defaultRiskClass.requiresApproval ? .highRisk : .default
        )
        
        goals.append(goal)
        updateAggregates()
        
        emitEvent(.goalCreated, goalId: goal.id, message: "Goal created: \(title)")
        
        // Auto-approve low-risk goals
        if !goal.riskClass.requiresApproval {
            approveGoal(goalId: goal.id, approverId: "system_auto")
        }
        
        return goal
    }
    
    func approveGoal(goalId: String, approverId: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        guard goal.status == .draft || goal.status == .pendingApproval else {
            return false
        }
        
        goal.status = .approved
        goal.governance.approverIds.append(approverId)
        goals[index] = goal
        
        emitEvent(.goalApproved, goalId: goalId, message: "Goal approved by \(approverId)")
        
        // Auto-start approved goals
        startGoal(goalId: goalId)
        
        return true
    }
    
    func startGoal(goalId: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        guard goal.status == .approved || goal.status == .paused else {
            return false
        }
        
        // Check kill switch
        if killSwitchActive {
            emitEvent(.goalFailed, goalId: goalId, message: "Cannot start goal - kill switch active")
            return false
        }
        
        // Check budget
        if goal.budgetUsd + totalBudgetUsed > globalBudgetLimit {
            emitEvent(.budgetWarning, goalId: goalId, message: "Global budget limit would be exceeded")
            return false
        }
        
        goal.status = .active
        goal.startedAt = Date()
        goal.estimatedCompletionAt = Date().addingTimeInterval(TimeInterval(goal.metrics.tasksTotal * 10 * 60)) // Estimate: 10 min per task
        goals[index] = goal
        
        activeGoalCount += 1
        updateAggregates()
        
        emitEvent(.goalStarted, goalId: goalId, message: "Goal started: \(goal.title)")
        
        // Create initial tasks based on template
        createDefaultTasks(for: goal)
        
        // Spawn agents if needed
        spawnAgentsForGoal(goal)
        
        return true
    }
    
    func pauseGoal(goalId: String, reason: String = "Manual pause") -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        guard goal.status == .active else {
            return false
        }
        
        goal.status = .paused
        goals[index] = goal
        
        emitEvent(.goalPaused, goalId: goalId, message: "Goal paused: \(reason)")
        
        return true
    }
    
    func resumeGoal(goalId: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        guard goal.status == .paused else {
            return false
        }
        
        goal.status = .active
        goals[index] = goal
        
        emitEvent(.goalResumed, goalId: goalId, message: "Goal resumed")
        
        return true
    }
    
    func completeGoal(goalId: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        goal.status = .completed
        goal.progress = 1.0
        goal.completedAt = Date()
        goals[index] = goal
        
        activeGoalCount = max(0, activeGoalCount - 1)
        completedGoalCount += 1
        updateAggregates()
        
        emitEvent(.goalCompleted, goalId: goalId, message: "Goal completed: \(goal.title)")
        
        // Complete parent goal if all children done
        if let parentId = goal.parentGoalId {
            checkParentGoalCompletion(parentId: parentId)
        }
        
        return true
    }
    
    func failGoal(goalId: String, reason: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        goal.status = .failed
        goals[index] = goal
        
        activeGoalCount = max(0, activeGoalCount - 1)
        updateAggregates()
        
        emitEvent(.goalFailed, goalId: goalId, message: "Goal failed: \(reason)")
        
        return true
    }
    
    func cancelGoal(goalId: String) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        goal.status = .cancelled
        goals[index] = goal
        
        activeGoalCount = max(0, activeGoalCount - 1)
        updateAggregates()
        
        emitEvent(.goalCancelled, goalId: goalId, message: "Goal cancelled: \(goal.title)")
        
        return true
    }
    
    func updateGoalProgress(goalId: String, progress: Double) {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return
        }
        
        goals[index].progress = max(0.0, min(1.0, progress))
        updateAggregates()
        
        if progress >= 1.0 {
            completeGoal(goalId: goalId)
        }
    }
    
    // MARK: - Task Management
    
    func createTask(
        goalId: String,
        title: String,
        description: String = "",
        assignedAgentId: String? = nil,
        dependencies: [String] = [],
        estimatedMinutes: Int = 30
    ) -> NEXTask {
        let task = NEXTask(
            id: "task_\(UUID().uuidString.prefix(8))",
            goalId: goalId,
            title: title,
            description: description,
            status: dependencies.isEmpty ? .pending : .blocked,
            assignedAgentId: assignedAgentId,
            dependencies: dependencies,
            estimatedMinutes: estimatedMinutes,
            actualMinutes: nil,
            createdAt: Date(),
            startedAt: nil,
            completedAt: nil
        )
        
        tasks.append(task)
        
        // Update goal metrics
        if let index = goals.firstIndex(where: { $0.id == goalId }) {
            goals[index].metrics.tasksTotal += 1
        }
        
        emitEvent(.taskCreated, goalId: goalId, message: "Task created: \(title)")
        
        return task
    }
    
    func completeTask(taskId: String) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else {
            return false
        }
        
        var task = tasks[index]
        task.status = .completed
        task.completedAt = Date()
        
        if let startedAt = task.startedAt {
            task.actualMinutes = Int(Date().timeIntervalSince(startedAt) / 60)
        }
        
        tasks[index] = task
        
        // Update goal metrics
        if let goalIndex = goals.firstIndex(where: { $0.id == task.goalId }) {
            goals[goalIndex].metrics.tasksCompleted += 1
            updateGoalProgressFromTasks(goalId: task.goalId)
        }
        
        // Unblock dependent tasks
        unblockDependentTasks(completedTaskId: taskId)
        
        emitEvent(.taskCompleted, goalId: task.goalId, message: "Task completed: \(task.title)")
        
        return true
    }
    
    // MARK: - Governance & Approvals
    
    func requestApproval(
        goalId: String,
        agentId: String,
        action: String,
        summary: String,
        riskClass: RiskClass,
        evidenceRefs: [String] = []
    ) -> ApprovalRequest {
        let request = ApprovalRequest(
            id: "appr_\(UUID().uuidString.prefix(8))",
            goalId: goalId,
            agentId: agentId,
            action: action,
            summary: summary,
            riskClass: riskClass,
            status: .pending,
            requestedAt: Date(),
            respondedAt: nil,
            approverId: nil,
            evidenceRefs: evidenceRefs
        )
        
        approvalRequests.append(request)
        pendingApprovalCount += 1
        
        emitEvent(.approvalRequested, goalId: goalId, message: "Approval requested: \(action)")
        
        // Auto-approve low risk
        if !riskClass.requiresApproval {
            approveRequest(requestId: request.id, approverId: "system_auto")
        }
        
        return request
    }
    
    func approveRequest(requestId: String, approverId: String) -> Bool {
        guard let index = approvalRequests.firstIndex(where: { $0.id == requestId }) else {
            return false
        }
        
        var request = approvalRequests[index]
        request.status = .approved
        request.approverId = approverId
        request.respondedAt = Date()
        approvalRequests[index] = request
        
        pendingApprovalCount = max(0, pendingApprovalCount - 1)
        
        emitEvent(.approvalGranted, goalId: request.goalId, message: "Request approved: \(request.action)")
        
        return true
    }
    
    func rejectRequest(requestId: String, reason: String) -> Bool {
        guard let index = approvalRequests.firstIndex(where: { $0.id == requestId }) else {
            return false
        }
        
        var request = approvalRequests[index]
        request.status = .rejected
        request.respondedAt = Date()
        approvalRequests[index] = request
        
        pendingApprovalCount = max(0, pendingApprovalCount - 1)
        
        emitEvent(.approvalRejected, goalId: request.goalId, message: "Request rejected: \(reason)")
        
        return true
    }
    
    // MARK: - Kill Switch
    
    func activateKillSwitch(reason: String = "Manual activation") {
        killSwitchActive = true
        
        // Pause all active goals
        for (index, var goal) in goals.enumerated() where goal.status == .active {
            goal.status = .paused
            goals[index] = goal
            emitEvent(.killSwitchActivated, goalId: goal.id, message: "Goal paused by kill switch")
        }
        
        activeGoalCount = 0
        
        emitEvent(.killSwitchActivated, goalId: nil, message: "KILL SWITCH ACTIVATED: \(reason)")
    }
    
    func deactivateKillSwitch() {
        killSwitchActive = false
        emitEvent(.systemHealthCheck, goalId: nil, message: "Kill switch deactivated - system resuming")
    }
    
    // MARK: - Budget Management
    
    func spendBudget(goalId: String, amountUsd: Double) -> Bool {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return false
        }
        
        var goal = goals[index]
        
        // Check if this would exceed budget
        if goal.budgetUsedUsd + amountUsd > goal.budgetUsd {
            emitEvent(.budgetWarning, goalId: goalId, message: "Goal budget warning: \(goal.title)")
            
            if goal.governance.autoPauseOnBudgetWarning {
                pauseGoal(goalId: goalId, reason: "Budget warning threshold")
            }
            return false
        }
        
        // Check global budget
        if totalBudgetUsed + amountUsd > globalBudgetLimit {
            emitEvent(.budgetExceeded, goalId: goalId, message: "Global budget exceeded")
            return false
        }
        
        goal.budgetUsedUsd += amountUsd
        goals[index] = goal
        totalBudgetUsed += amountUsd
        
        return true
    }
    
    // MARK: - Risk Management
    
    func escalateRisk(goalId: String, newRiskClass: RiskClass) {
        guard let index = goals.firstIndex(where: { $0.id == goalId }) else {
            return
        }
        
        goals[index].riskClass = newRiskClass
        
        emitEvent(.riskEscalated, goalId: goalId, message: "Risk escalated to \(newRiskClass.displayName)")
        
        if goals[index].governance.autoPauseOnRiskEscalation && newRiskClass.requiresApproval {
            pauseGoal(goalId: goalId, reason: "Risk escalation to \(newRiskClass.displayName)")
        }
    }
    
    // MARK: - Queries
    
    func goals(forStatus status: GoalStatus) -> [NEXGoal] {
        goals.filter { $0.status == status }
    }
    
    func goals(forConstellation constellation: String) -> [NEXGoal] {
        goals.filter { $0.assignedConstellation == constellation }
    }
    
    func tasks(forGoal goalId: String) -> [NEXTask] {
        tasks.filter { $0.goalId == goalId }
    }
    
    func pendingApprovals() -> [ApprovalRequest] {
        approvalRequests.filter { $0.status == .pending }
    }
    
    func recentEvents(limit: Int = 20) -> [NEXSystemEvent] {
        Array(systemEvents.prefix(limit))
    }
    
    // MARK: - Private Methods
    
    private func setupEventListeners() {
        // Listen for debate engine events
        _ = eventBus.subscribe(eventType: "debate.started") { [weak self] event in
            // Could auto-create goals for debates
        }
        
        _ = eventBus.subscribe(eventType: "model.inference") { [weak self] event in
            if case .modelInferenceCompleted(let inference) = event {
                // Track costs against goals
                self?.trackInferenceCost(agentId: inference.agentId, costUsd: inference.costUsd, tokensUsed: inference.inputTokens + inference.outputTokens)
            }
        }
    }
    
    private func trackInferenceCost(agentId: UUID, costUsd: Double, tokensUsed: Int) {
        // Find active goal using this model and track cost
        for (index, var goal) in goals.enumerated() where goal.status == .active {
            goal.budgetUsedUsd += costUsd
            goal.metrics.tokensUsed += tokensUsed
            goal.metrics.apiCalls += 1
            goals[index] = goal
            break // Track against first active goal for simplicity
        }
        
        totalBudgetUsed += costUsd
    }
    
    private func createDefaultTasks(for goal: NEXGoal) {
        // Create 3-5 default tasks based on goal template/type
        let taskCount = Int.random(in: 3...5)
        let taskTypes = ["Analysis", "Research", "Synthesis", "Review", "Documentation"]
        
        var previousTaskId: String?
        
        for i in 0..<taskCount {
            let task = createTask(
                goalId: goal.id,
                title: "\(taskTypes[i % taskTypes.count]) Phase \(i + 1)",
                description: "Automated task for \(goal.title)",
                assignedAgentId: goal.assignedAgentIds.randomElement(),
                dependencies: previousTaskId != nil ? [previousTaskId!] : [],
                estimatedMinutes: Int.random(in: 10...30)
            )
            previousTaskId = task.id
        }
    }
    
    private func spawnAgentsForGoal(_ goal: NEXGoal) {
        // Emit events to spawn agents (actual spawning handled by AgentRegistry)
        for agentId in goal.assignedAgentIds {
            emitEvent(.agentSpawned, goalId: goal.id, message: "Spawning agent \(agentId) for goal")
        }
    }
    
    private func unblockDependentTasks(completedTaskId: String) {
        let dependentTasks = tasks.filter { $0.dependencies.contains(completedTaskId) }
        
        for var task in dependentTasks {
            // Check if all dependencies are now complete
            let allDepsComplete = task.dependencies.allSatisfy { depId in
                tasks.first { $0.id == depId }?.status == .completed
            }
            
            if allDepsComplete && task.status == .blocked {
                if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                    task.status = .pending
                    tasks[index] = task
                }
            }
        }
    }
    
    private func updateGoalProgressFromTasks(goalId: String) {
        let goalTasks = tasks.filter { $0.goalId == goalId }
        guard !goalTasks.isEmpty else { return }
        
        let completedCount = goalTasks.filter { $0.status == .completed }.count
        let progress = Double(completedCount) / Double(goalTasks.count)
        
        updateGoalProgress(goalId: goalId, progress: progress)
    }
    
    private func checkParentGoalCompletion(parentId: String) {
        guard let parentIndex = goals.firstIndex(where: { $0.id == parentId }) else {
            return
        }
        
        let parent = goals[parentIndex]
        let childGoals = goals.filter { $0.parentGoalId == parentId }
        
        guard !childGoals.isEmpty else { return }
        
        let allChildrenComplete = childGoals.allSatisfy {
            $0.status == .completed || $0.status == .cancelled
        }
        
        if allChildrenComplete {
            completeGoal(goalId: parentId)
        }
    }
    
    private func updateAggregates() {
        let activeGoals = goals.filter { $0.status == .active }
        activeGoalCount = activeGoals.count
        
        let completedGoals = goals.filter { $0.status == .completed }
        completedGoalCount = completedGoals.count
        
        totalBudgetAllocated = goals.reduce(0) { $0 + $1.budgetUsd }
        totalBudgetUsed = goals.reduce(0) { $0 + $1.budgetUsedUsd }
        
        let totalProgress = activeGoals.reduce(0.0) { $0 + $1.progress }
        averageGoalProgress = activeGoals.isEmpty ? 0.0 : totalProgress / Double(activeGoals.count)
    }
    
    private func startHealthMonitoring() {
        healthCheckTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.performHealthCheck()
            }
        }
    }
    
    private func startBudgetMonitoring() {
        budgetMonitorTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkBudgetLimits()
            }
        }
    }
    
    private func performHealthCheck() {
        // Calculate system health score
        var health = 100.0
        
        // Deduct for failed goals
        let failedGoals = goals.filter { $0.status == .failed }.count
        health -= Double(failedGoals) * 10.0
        
        // Deduct for budget overruns
        let overBudgetGoals = goals.filter { $0.budgetUsedUsd > $0.budgetUsd }.count
        health -= Double(overBudgetGoals) * 5.0
        
        // Deduct for stale goals (active > 24 hours)
        let staleGoals = goals.filter {
            $0.status == .active &&
            ($0.startedAt?.timeIntervalSinceNow ?? 0) < -86400
        }.count
        health -= Double(staleGoals) * 2.0
        
        systemHealthScore = max(0.0, min(100.0, health))
        
        emitEvent(.systemHealthCheck, goalId: nil, message: "Health check: \(Int(systemHealthScore))%")
    }
    
    private func checkBudgetLimits() {
        let budgetUsageRatio = totalBudgetUsed / globalBudgetLimit
        
        if budgetUsageRatio > 0.9 {
            emitEvent(.budgetWarning, goalId: nil, message: "Global budget at 90% - \(Int(budgetUsageRatio * 100))% used")
            
            if autoPauseEnabled {
                // Pause lowest priority active goals
                let pausableGoals = goals
                    .filter { $0.status == .active }
                    .sorted { $0.priority.score < $1.priority.score }
                
                if let goalToPause = pausableGoals.first {
                    pauseGoal(goalId: goalToPause.id, reason: "Budget conservation")
                }
            }
        }
    }
    
    private func emitEvent(_ type: NEXEventType, goalId: String?, message: String) {
        let event = NEXSystemEvent(
            id: "evt_\(UUID().uuidString.prefix(8))",
            type: type,
            goalId: goalId,
            agentId: nil,
            message: message,
            timestamp: Date(),
            metadata: nil
        )
        
        systemEvents.insert(event, at: 0)
        
        // Keep only last 100 events
        if systemEvents.count > 100 {
            systemEvents.removeLast(systemEvents.count - 100)
        }
        
        // Also emit to EventBus for other components
        // This enables loose coupling between NEX and other systems
    }
    
    private func loadInitialData() {
        // Create sample goals for demonstration
        createSampleGoals()
    }
    
    private func createSampleGoals() {
        // Research goal
        let researchGoal = createGoal(
            title: "AGI Timeline Research",
            description: "Research and analyze predictions for AGI arrival timelines",
            objective: "Produce comprehensive report on AGI arrival probability by 2032",
            priority: .high,
            template: .research,
            assignedConstellation: "Research",
            assignedAgentIds: ["FactAgent", "AnalystAgent"]
        )
        
        // Debate prep goal
        let debateGoal = createGoal(
            title: "Prepare Mars Colony Debate",
            description: "Prepare arguments and evidence for upcoming debate on Mars colonization",
            objective: "Develop winning strategy for Mars colonization debate",
            priority: .critical,
            template: .debatePrep,
            assignedConstellation: "Debate",
            assignedAgentIds: ["Athena", "Prometheus"]
        )
        
        // Content goal
        let contentGoal = createGoal(
            title: "Weekly Forecast Summary",
            description: "Generate weekly summary of debate outcomes and predictions",
            objective: "Publish engaging content summarizing week's debate results",
            priority: .medium,
            template: .contentCreation,
            assignedConstellation: "Content",
            assignedAgentIds: ["WriterAgent"]
        )
        
        // Set some progress
        updateGoalProgress(goalId: researchGoal.id, progress: 0.65)
        updateGoalProgress(goalId: debateGoal.id, progress: 0.30)
        updateGoalProgress(goalId: contentGoal.id, progress: 0.90)
    }
    
    deinit {
        healthCheckTimer?.invalidate()
        budgetMonitorTimer?.invalidate()
    }
}
