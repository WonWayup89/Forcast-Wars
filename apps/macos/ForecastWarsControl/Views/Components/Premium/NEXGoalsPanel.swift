import SwiftUI

// MARK: - NEX Goals & Governance Panel
/// Premium UI for managing NEX goals, approvals, and governance

struct NEXGoalsPanel: View {
    @StateObject private var nexController = NEXController()
    @State private var selectedTab: NEXTab = .goals
    @State private var selectedGoal: NEXGoal?
    @State private var showCreateGoalSheet = false
    @State private var showKillSwitchConfirmation = false
    
    enum NEXTab: String, CaseIterable {
        case goals = "Goals"
        case approvals = "Approvals"
        case governance = "Governance"
        case analytics = "Analytics"
        
        var icon: String {
            switch self {
            case .goals: return "target"
            case .approvals: return "checkmark.shield"
            case .governance: return "shield.lefthalf.filled"
            case .analytics: return "chart.bar"
            }
        }
    }
    
    var body: some View {
        GlassCardPremium(
            style: .default,
            cornerRadius: 16,
            padding: 0,
            accentColor: .purple
        ) {
            VStack(spacing: 0) {
                // Header with NEX branding
                header
                
                Divider().background(Color.white.opacity(0.08))
                
                // Tab selector
                tabSelector
                
                Divider().background(Color.white.opacity(0.08))
                
                // Content based on tab
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        switch selectedTab {
                        case .goals:
                            goalsContent
                        case .approvals:
                            approvalsContent
                        case .governance:
                            governanceContent
                        case .analytics:
                            analyticsContent
                        }
                    }
                    .padding(16)
                }
                .frame(maxHeight: 400)
            }
        }
        .sheet(isPresented: $showCreateGoalSheet) {
            CreateGoalSheet(nexController: nexController)
        }
        .alert("Activate Kill Switch?", isPresented: $showKillSwitchConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Activate", role: .destructive) {
                nexController.activateKillSwitch(reason: "Manual activation from dashboard")
            }
        } message: {
            Text("This will immediately pause all active goals and stop all agent operations. Are you sure?")
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            // NEX Logo/Brand
            HStack(spacing: 8) {
                Image(systemName: "cpu")
                    .font(.system(size: 18, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.purple)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("NEX")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text("Neural Execution Xystem")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            
            Spacer()
            
            // System Health
            HStack(spacing: 6) {
                Circle()
                    .fill(nexController.systemHealthScore > 80 ? Color.green : (nexController.systemHealthScore > 50 ? Color.yellow : Color.red))
                    .frame(width: 8, height: 8)
                
                Text("\(Int(nexController.systemHealthScore))%")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.05))
            )
            
            // Kill Switch Button
            Button(action: { showKillSwitchConfirmation = true }) {
                Image(systemName: nexController.killSwitchActive ? "exclamationmark.octagon.fill" : "exclamationmark.octagon")
                    .font(.system(size: 14, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(nexController.killSwitchActive ? Color.red : Color.white.opacity(0.6))
            }
            .buttonStyle(.plain)
            .disabled(nexController.killSwitchActive)
            .help(nexController.killSwitchActive ? "Kill switch is ACTIVE" : "Activate kill switch")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [Color.purple.opacity(0.1), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
    
    // MARK: - Tab Selector
    
    private var tabSelector: some View {
        HStack(spacing: 0) {
            ForEach(NEXTab.allCases, id: \.self) { tab in
                Button(action: { selectedTab = tab }) {
                    HStack(spacing: 6) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 12, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                        
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: selectedTab == tab ? .semibold : .medium))
                    }
                    .foregroundColor(selectedTab == tab ? .white : .white.opacity(0.5))
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(
                        selectedTab == tab ?
                            Color.white.opacity(0.08) :
                            Color.clear
                    )
                }
                .buttonStyle(.plain)
                
                if tab != NEXTab.allCases.last {
                    Divider()
                        .background(Color.white.opacity(0.08))
                }
            }
        }
    }
    
    // MARK: - Goals Content
    
    private var goalsContent: some View {
        VStack(spacing: 16) {
            // Summary stats
            HStack(spacing: 12) {
                GoalStatCard(
                    title: "Active",
                    value: "\(nexController.activeGoalCount)",
                    color: .green,
                    icon: "play.fill"
                )
                
                GoalStatCard(
                    title: "Completed",
                    value: "\(nexController.completedGoalCount)",
                    color: .cyan,
                    icon: "checkmark.circle.fill"
                )
                
                GoalStatCard(
                    title: "Budget",
                    value: "\(Int(nexController.totalBudgetUsed))/$\(Int(nexController.globalBudgetLimit))",
                    color: .orange,
                    icon: "dollarsign.circle"
                )
            }
            
            // Goals list
            VStack(spacing: 8) {
                HStack {
                    Text("Active Goals")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button(action: { showCreateGoalSheet = true }) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 10))
                            Text("New Goal")
                                .font(.system(size: 10))
                        }
                        .foregroundColor(.purple)
                    }
                    .buttonStyle(.plain)
                }
                
                ForEach(nexController.goals.filter { $0.status == .active || $0.status == .approved }.prefix(5)) { goal in
                    GoalRow(goal: goal, isSelected: selectedGoal?.id == goal.id) {
                        selectedGoal = goal
                    }
                }
            }
            
            // Progress overview
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Average Progress")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Text("\(Int(nexController.averageGoalProgress * 100))%")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 6)
                        
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [.purple, .cyan],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * nexController.averageGoalProgress, height: 6)
                    }
                }
                .frame(height: 6)
            }
        }
    }
    
    // MARK: - Approvals Content
    
    private var approvalsContent: some View {
        VStack(spacing: 16) {
            // Pending count
            HStack {
                Text("Pending Approvals")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                
                Spacer()
                
                if nexController.pendingApprovalCount > 0 {
                    Text("\(nexController.pendingApprovalCount)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.orange)
                        )
                }
            }
            
            // Approval requests list
            if nexController.pendingApprovals().isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.green.opacity(0.5))
                    
                    Text("No Pending Approvals")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text("All requests have been reviewed")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.3))
                }
                .padding(.vertical, 40)
            } else {
                ForEach(nexController.pendingApprovals().prefix(5)) { request in
                    ApprovalRequestRow(
                        request: request,
                        onApprove: {
                            nexController.approveRequest(requestId: request.id, approverId: "user_001")
                        },
                        onReject: {
                            nexController.rejectRequest(requestId: request.id, reason: "Rejected by operator")
                        }
                    )
                }
            }
            
            // Recent history
            if !nexController.approvalRequests.filter({ $0.status != .pending }).isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recent Decisions")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                    
                    ForEach(nexController.approvalRequests.filter { $0.status != .pending }.prefix(3)) { request in
                        HStack {
                            Image(systemName: request.status == .approved ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(request.status.color)
                            
                            Text(request.action)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.7))
                            
                            Spacer()
                            
                            Text(request.status.rawValue)
                                .font(.system(size: 9))
                                .foregroundColor(request.status.color)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Governance Content
    
    private var governanceContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Kill Switch Status
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Kill Switch")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Text(nexController.killSwitchActive ? "ACTIVE - All operations paused" : "Inactive - Normal operations")
                        .font(.system(size: 10))
                        .foregroundColor(nexController.killSwitchActive ? .red : .green)
                }
                
                Spacer()
                
                Button(action: {
                    if nexController.killSwitchActive {
                        nexController.deactivateKillSwitch()
                    } else {
                        showKillSwitchConfirmation = true
                    }
                }) {
                    Text(nexController.killSwitchActive ? "Deactivate" : "Activate")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(nexController.killSwitchActive ? .green : .red)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(nexController.killSwitchActive ? Color.green : Color.red, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(nexController.killSwitchActive ? Color.red.opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(nexController.killSwitchActive ? Color.red.opacity(0.3) : Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
            
            // Budget Controls
            VStack(alignment: .leading, spacing: 12) {
                Text("Budget Controls")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                
                HStack {
                    Text("Global Budget Limit")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Text("$\(Int(nexController.globalBudgetLimit))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                }
                
                HStack {
                    Text("Auto-pause on Budget Warning")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Toggle("", isOn: .constant(true))
                        .toggleStyle(.switch)
                        .scaleEffect(0.7)
                }
            }
            
            Divider().background(Color.white.opacity(0.08))
            
            // Risk Thresholds
            VStack(alignment: .leading, spacing: 12) {
                Text("Risk Thresholds")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                
                HStack {
                    Text("Max Auto-Approved Risk")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Text("Moderate")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.yellow.opacity(0.2))
                        )
                }
                
                HStack {
                    Text("Auto-pause on Risk Escalation")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Toggle("", isOn: .constant(true))
                        .toggleStyle(.switch)
                        .scaleEffect(0.7)
                }
            }
            
            Divider().background(Color.white.opacity(0.08))
            
            // Audit Settings
            VStack(alignment: .leading, spacing: 12) {
                Text("Audit & Compliance")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                
                HStack {
                    Text("Default Audit Level")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Text("Standard (30 days)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                }
            }
        }
    }
    
    // MARK: - Analytics Content
    
    private var analyticsContent: some View {
        VStack(spacing: 16) {
            // Metrics cards
            HStack(spacing: 12) {
                MetricCard(
                    title: "Success Rate",
                    value: "94%",
                    trend: "↑ 3%",
                    color: .green
                )
                
                MetricCard(
                    title: "Avg Completion",
                    value: "2.4h",
                    trend: "↓ 15m",
                    color: .cyan
                )
                
                MetricCard(
                    title: "Cost Efficiency",
                    value: "$0.42",
                    trend: "↓ 8%",
                    color: .orange
                )
            }
            
            // Recent events
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("System Events")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button("View All") {}
                        .font(.system(size: 10))
                        .foregroundColor(.purple)
                        .buttonStyle(.plain)
                }
                
                ForEach(nexController.recentEvents(limit: 5)) { event in
                    NEXEventRow(event: event)
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct GoalStatCard: View {
    let title: String
    let value: String
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

struct GoalRow: View {
    let goal: NEXGoal
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                // Status icon
                Image(systemName: goal.status.icon)
                    .font(.system(size: 12, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(goal.status.color)
                    .frame(width: 20)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        // Priority badge
                        Text(goal.priority.rawValue)
                            .font(.system(size: 8))
                            .foregroundColor(goal.priority.color)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(goal.priority.color.opacity(0.15))
                            )
                        
                        // Risk badge
                        Text(goal.riskClass.rawValue)
                            .font(.system(size: 8))
                            .foregroundColor(goal.riskClass.color)
                    }
                }
                
                Spacer()
                
                // Progress
                Text("\(Int(goal.progress * 100))%")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.purple.opacity(0.15) : Color.white.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isSelected ? Color.purple.opacity(0.4) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct ApprovalRequestRow: View {
    let request: ApprovalRequest
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(.orange)
                
                Text(request.action)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text(request.riskClass.displayName)
                    .font(.system(size: 9))
                    .foregroundColor(request.riskClass.color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(request.riskClass.color.opacity(0.15))
                    )
            }
            
            Text(request.summary)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(2)
            
            HStack(spacing: 8) {
                Button(action: onApprove) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .semibold))
                        Text("Approve")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.green.opacity(0.7))
                    )
                }
                .buttonStyle(.plain)
                
                Button(action: onReject) {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .semibold))
                        Text("Reject")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.red.opacity(0.7))
                    )
                }
                .buttonStyle(.plain)
                
                Spacer()
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let trend: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
            
            Text(trend)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(trend.contains("↑") ? .green : (trend.contains("↓") ? .orange : .white))
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.03))
        )
    }
}

struct NEXEventRow: View {
    let event: NEXSystemEvent
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(eventColor)
                .frame(width: 6, height: 6)
            
            Text(event.message)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.7))
                .lineLimit(1)
            
            Spacer()
            
            Text(timeAgo)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.4))
        }
    }
    
    private var eventColor: Color {
        switch event.type {
        case .goalCompleted: return .green
        case .goalFailed, .budgetExceeded: return .red
        case .budgetWarning, .approvalRequested: return .orange
        case .riskEscalated: return .yellow
        default: return .cyan
        }
    }
    
    private var timeAgo: String {
        let interval = Date().timeIntervalSince(event.timestamp)
        if interval < 60 { return "\(Int(interval))s" }
        if interval < 3600 { return "\(Int(interval / 60))m" }
        return "\(Int(interval / 3600))h"
    }
}

// MARK: - Create Goal Sheet

struct CreateGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    let nexController: NEXController
    
    @State private var title = ""
    @State private var description = ""
    @State private var objective = ""
    @State private var priority: GoalPriority = .medium
    @State private var template: GoalTemplate = .custom
    @State private var constellation = ""
    @State private var budget: Double = 50.0
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Create New Goal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Button("Cancel") { dismiss() }
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
                    .buttonStyle(.plain)
            }
            .padding()
            .background(Color.black.opacity(0.3))
            
            Divider().background(Color.white.opacity(0.1))
            
            // Form
            Form {
                Section("Goal Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description)
                    TextField("Objective", text: $objective)
                }
                
                Section("Configuration") {
                    Picker("Priority", selection: $priority) {
                        ForEach(GoalPriority.allCases, id: \.self) { p in
                            Text(p.displayName).tag(p)
                        }
                    }
                    
                    Picker("Template", selection: $template) {
                        ForEach(GoalTemplate.allCases, id: \.self) { t in
                            Text(t.displayName).tag(t)
                        }
                    }
                    
                    TextField("Constellation", text: $constellation)
                }
                
                Section("Budget") {
                    HStack {
                        Text("Budget: $\(Int(budget))")
                        Slider(value: $budget, in: 10...500, step: 10)
                    }
                }
            }
            .formStyle(.grouped)
            .padding()
            
            Divider().background(Color.white.opacity(0.1))
            
            // Footer
            HStack {
                Spacer()
                
                Button("Create Goal") {
                    createGoal()
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(title.isEmpty)
            }
            .padding()
        }
        .frame(width: 450, height: 500)
        .background(Color.black)
    }
    
    private func createGoal() {
        _ = nexController.createGoal(
            title: title,
            description: description,
            objective: objective,
            priority: priority,
            template: template,
            assignedConstellation: constellation.isEmpty ? nil : constellation,
            assignedAgentIds: template.suggestedAgents
        )
        dismiss()
    }
}
