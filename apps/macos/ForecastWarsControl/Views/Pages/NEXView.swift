import SwiftUI

// MARK: - NEX View
/// Main view for NEX Goals & Governance system

struct NEXView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedView: NEXViewType = .dashboard
    
    enum NEXViewType: String, CaseIterable {
        case dashboard = "Dashboard"
        case goals = "All Goals"
        case missions = "Active Missions"
        case governance = "Governance"
        
        var icon: String {
            switch self {
            case .dashboard: return "gauge.with.dots.needle.67percent"
            case .goals: return "list.bullet.rectangle"
            case .missions: return "bolt.fill"
            case .governance: return "shield.checkered"
            }
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Left sidebar navigation
            sidebar
            
            // Main content area
            mainContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(16)
    }
    
    // MARK: - Sidebar
    
    private var sidebar: some View {
        VStack(spacing: 8) {
            // NEX Header
            VStack(spacing: 4) {
                HStack {
                    Image(systemName: "cpu")
                        .font(.system(size: 20, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.purple)
                    
                    Text("NEX")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
                
                Text("Neural Execution Xystem")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(.vertical, 12)
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // View selector
            ForEach(NEXViewType.allCases, id: \.self) { viewType in
                SidebarButton(
                    icon: viewType.icon,
                    title: viewType.rawValue,
                    isSelected: selectedView == viewType
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedView = viewType
                    }
                }
            }
            
            Spacer()
            
            // System stats mini card
            SystemStatsMiniCard()
        }
        .padding(12)
        .frame(width: 180)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Main Content
    
    @ViewBuilder
    private var mainContent: some View {
        switch selectedView {
        case .dashboard:
            NEXDashboardView()
        case .goals:
            NEXAllGoalsView()
        case .missions:
            NEXMissionsView()
        case .governance:
            NEXGovernanceView()
        }
    }
}

// MARK: - Sidebar Button

struct SidebarButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isSelected ? Color.purple : Color.white.opacity(0.5))
                    .frame(width: 20)
                
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.purple.opacity(0.15) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isSelected ? Color.purple.opacity(0.3) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - System Stats Mini Card

struct SystemStatsMiniCard: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("System Status")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                
                Spacer()
            }
            
            VStack(spacing: 8) {
                StatRow(
                    label: "Active Goals",
                    value: "\(appState.nexController.activeGoalCount)",
                    color: .green
                )
                
                StatRow(
                    label: "Pending Approvals",
                    value: "\(appState.nexController.pendingApprovalCount)",
                    color: .orange
                )
                
                StatRow(
                    label: "Budget Used",
                    value: "\(Int(appState.nexController.totalBudgetUsed))/$\(Int(appState.nexController.globalBudgetLimit))",
                    color: .cyan
                )
                
                StatRow(
                    label: "Health",
                    value: "\(Int(appState.nexController.systemHealthScore))%",
                    color: appState.nexController.systemHealthScore > 80 ? .green : (appState.nexController.systemHealthScore > 50 ? .yellow : .red)
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }
}

struct StatRow: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
            
            Spacer()
            
            Text(value)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - NEX Dashboard View

struct NEXDashboardView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 16) {
            // Top row - summary cards
            HStack(spacing: 12) {
                DashboardCard(
                    title: "Active Goals",
                    value: "\(appState.nexController.activeGoalCount)",
                    subtitle: "In Progress",
                    icon: "target",
                    color: .purple,
                    trend: "↑ 2 this week"
                )
                
                DashboardCard(
                    title: "Success Rate",
                    value: "94%",
                    subtitle: "Goals Completed",
                    icon: "checkmark.circle.fill",
                    color: .green,
                    trend: "↑ 3%"
                )
                
                DashboardCard(
                    title: "Budget Efficiency",
                    value: "$\(Int(appState.nexController.totalBudgetUsed))",
                    subtitle: "of $\(Int(appState.nexController.globalBudgetLimit)) allocated",
                    icon: "dollarsign.circle.fill",
                    color: .cyan,
                    trend: "↓ 12% cost"
                )
                
                DashboardCard(
                    title: "System Health",
                    value: "\(Int(appState.nexController.systemHealthScore))%",
                    subtitle: appState.nexController.systemHealthScore > 80 ? "Optimal" : "Needs Attention",
                    icon: "heart.fill",
                    color: appState.nexController.systemHealthScore > 80 ? .green : .yellow,
                    trend: nil
                )
            }
            
            // Middle row - active goals panel + approvals
            HStack(spacing: 12) {
                NEXGoalsPanel()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Quick approvals panel
                QuickApprovalsPanel()
                    .frame(width: 300)
            }
        }
    }
}

// MARK: - Dashboard Card

struct DashboardCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    let trend: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(color)
                
                Spacer()
                
                if let trend = trend {
                    Text(trend)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(trend.contains("↑") ? .green : (trend.contains("↓") ? .orange : .white))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(trend.contains("↑") ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                        )
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
            }
            
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Quick Approvals Panel

struct QuickApprovalsPanel: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCardPremium(
            style: .default,
            cornerRadius: 16,
            padding: 0,
            accentColor: .orange
        ) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("PENDING APPROVALS")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                        .tracking(1)
                    
                    Spacer()
                    
                    if appState.nexController.pendingApprovalCount > 0 {
                        Text("\(appState.nexController.pendingApprovalCount)")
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
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // Approvals list
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        if appState.nexController.pendingApprovals().isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.green.opacity(0.5))
                                
                                Text("All Clear")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.5))
                                
                                Text("No pending approvals")
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.3))
                            }
                            .padding(.vertical, 40)
                        } else {
                            ForEach(appState.nexController.pendingApprovals().prefix(5)) { request in
                                CompactApprovalRow(request: request)
                            }
                        }
                    }
                    .padding(12)
                }
            }
        }
    }
}

struct CompactApprovalRow: View {
    let request: ApprovalRequest
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.orange)
                
                Text(request.action)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Spacer()
                
                Text(request.riskClass.displayName)
                    .font(.system(size: 8))
                    .foregroundColor(request.riskClass.color)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(
                        RoundedRectangle(cornerRadius: 3)
                            .fill(request.riskClass.color.opacity(0.15))
                    )
            }
            
            Text(request.summary)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
                .lineLimit(2)
            
            HStack(spacing: 6) {
                Button(action: {
                    appState.nexController.approveRequest(requestId: request.id, approverId: "user_001")
                }) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.green.opacity(0.7))
                        )
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    appState.nexController.rejectRequest(requestId: request.id, reason: "Rejected by operator")
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.red.opacity(0.7))
                        )
                }
                .buttonStyle(.plain)
                
                Spacer()
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Other Views (Placeholders)

struct NEXAllGoalsView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Filter bar
                HStack {
                    Text("All Goals")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    HStack(spacing: 8) {
                        FilterButton(title: "All", isSelected: true)
                        FilterButton(title: "Active", isSelected: false)
                        FilterButton(title: "Completed", isSelected: false)
                        FilterButton(title: "Failed", isSelected: false)
                    }
                }
                
                // Goals grid
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300))], spacing: 12) {
                    ForEach(appState.nexController.goals) { goal in
                        GoalDetailCard(goal: goal)
                    }
                }
            }
            .padding()
        }
    }
}

struct FilterButton: View {
    let title: String
    let isSelected: Bool
    
    var body: some View {
        Text(title)
            .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
            .foregroundColor(isSelected ? .white : .white.opacity(0.5))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(isSelected ? Color.purple.opacity(0.3) : Color.white.opacity(0.05))
            )
    }
}

struct GoalDetailCard: View {
    let goal: NEXGoal
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: goal.status.icon)
                    .font(.system(size: 14))
                    .foregroundColor(goal.status.color)
                
                Text(goal.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Spacer()
                
                Menu {
                    Button("Pause") {
                        appState.nexController.pauseGoal(goalId: goal.id)
                    }
                    Button("Resume") {
                        appState.nexController.resumeGoal(goalId: goal.id)
                    }
                    Button("Complete") {
                        appState.nexController.completeGoal(goalId: goal.id)
                    }
                    Divider()
                    Button("Cancel", role: .destructive) {
                        appState.nexController.cancelGoal(goalId: goal.id)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            
            Text(goal.description)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(2)
            
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 3)
                        .fill(
                            LinearGradient(
                                colors: [goal.status.color, goal.status.color.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * goal.progress, height: 6)
                }
            }
            .frame(height: 6)
            
            HStack {
                Text("\(Int(goal.progress * 100))% complete")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
                
                Spacer()
                
                Text("$\(Int(goal.budgetUsedUsd))/$\(Int(goal.budgetUsd))")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(goal.status.color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct NEXMissionsView: View {
    var body: some View {
        VStack {
            Image(systemName: "bolt.fill")
                .font(.system(size: 48))
                .foregroundColor(.purple.opacity(0.5))
                .padding(.bottom, 16)
            
            Text("Active Missions")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            Text("Mission execution details coming soon")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct NEXGovernanceView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Governance & Controls")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                // Kill Switch Card
                GovernanceCard(title: "Emergency Kill Switch") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: appState.nexController.killSwitchActive ? "exclamationmark.octagon.fill" : "exclamationmark.octagon")
                                .font(.system(size: 24))
                                .foregroundColor(appState.nexController.killSwitchActive ? .red : .green)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(appState.nexController.killSwitchActive ? "ACTIVE" : "Inactive")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(appState.nexController.killSwitchActive ? .red : .green)
                                
                                Text(appState.nexController.killSwitchActive ? "All operations paused" : "System operating normally")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                            
                            Spacer()
                        }
                        
                        Button(appState.nexController.killSwitchActive ? "Deactivate Kill Switch" : "Activate Kill Switch") {
                            if appState.nexController.killSwitchActive {
                                appState.nexController.deactivateKillSwitch()
                            } else {
                                appState.nexController.activateKillSwitch(reason: "Manual governance activation")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(appState.nexController.killSwitchActive ? .green : .red)
                    }
                }
                
                // Budget Controls
                GovernanceCard(title: "Budget Controls") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Global Budget Limit")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.7))
                            
                            Spacer()
                            
                            Text("$\(Int(appState.nexController.globalBudgetLimit))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        
                        HStack {
                            Text("Auto-pause on Budget Warning")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.7))
                            
                            Spacer()
                            
                            Toggle("", isOn: .constant(true))
                                .toggleStyle(.switch)
                                .scaleEffect(0.8)
                        }
                    }
                }
                
                // Risk Settings
                GovernanceCard(title: "Risk Management") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Max Auto-Approved Risk")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.7))
                            
                            Spacer()
                            
                            Text("Moderate")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.yellow)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.yellow.opacity(0.15))
                                )
                        }
                        
                        HStack {
                            Text("Auto-pause on Risk Escalation")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.7))
                            
                            Spacer()
                            
                            Toggle("", isOn: .constant(true))
                                .toggleStyle(.switch)
                                .scaleEffect(0.8)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

struct GovernanceCard<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
            
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }
}
