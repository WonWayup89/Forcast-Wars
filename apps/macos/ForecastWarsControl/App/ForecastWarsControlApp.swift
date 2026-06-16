import SwiftUI

@main
struct ForecastWarsControlApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1500, minHeight: 950)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        AgentConstellationDashboardPremium()
    }
}

enum SidebarTab: String, CaseIterable {
    case constellation = "Constellation"
    case debates = "Debates"
    case agents = "Agents"
    case memory = "Memory"
    case missions = "Missions"
    case vault = "Vault"
    case analytics = "Analytics"
    case settings = "Settings"
    
    var icon: String {
        switch self {
        case .constellation: return "sparkles"
        case .debates: return "bubble.left.and.bubble.right.fill"
        case .agents: return "person.3.fill"
        case .memory: return "brain.head.profile"
        case .missions: return "target"
        case .vault: return "lock.shield.fill"
        case .analytics: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape.fill"
        }
    }
    
    var subtitle: String {
        switch self {
        case .constellation: return "Live Overview"
        case .debates: return "Active Wars"
        case .agents: return "96 Agents"
        case .memory: return "Knowledge Core"
        case .missions: return "Active Tasks"
        case .vault: return "Secure Storage"
        case .analytics: return "System Insights"
        case .settings: return "Configuration"
        }
    }
}

// MARK: - New Sidebar

struct NewSidebarView: View {
    @Binding var selectedTab: SidebarTab
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 0) {
            // App Header
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    // App icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(
                                LinearGradient(
                                    colors: [FWColors.cyan.opacity(0.3), FWColors.violet.opacity(0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 36, height: 36)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(FWColors.cyan.opacity(0.5), lineWidth: 1)
                            )
                        
                        Image(systemName: "sparkles")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(FWColors.cyanGradient)
                    }
                    
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Arkhe")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("AgentOS")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(FWColors.cyan)
                    }
                }
                
                Text("The Constellation")
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.textMuted)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 24)
            
            Divider()
                .background(FWColors.glassBorder)
            
            // Navigation items
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(SidebarTab.allCases, id: \.self) { tab in
                        SidebarNavItem(
                            tab: tab,
                            isSelected: selectedTab == tab,
                            action: { selectedTab = tab }
                        )
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 16)
            }
            
            Spacer()
            
            // HERMES Card
            GlassCard(padding: 16, cornerRadius: 12, borderOpacity: 0.1) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        // Hermes avatar
                        Circle()
                            .fill(FWColors.cyan.opacity(0.3))
                            .frame(width: 40, height: 40)
                            .overlay(
                                Circle()
                                    .stroke(FWColors.cyan, lineWidth: 1)
                            )
                            .overlay(
                                Image(systemName: "cpu")
                                    .font(.system(size: 16))
                                    .foregroundColor(FWColors.cyan)
                            )
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("HERMES")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(FWColors.cyan)
                            
                            Text("Central Orchestrator")
                                .font(.system(size: 10))
                                .foregroundColor(FWColors.textMuted)
                        }
                    }
                    
                    Text("Orchestrating 127 agents")
                        .font(.system(size: 10))
                        .foregroundColor(FWColors.textMuted)
                    
                    Text("Across 8 constellations")
                        .font(.system(size: 10))
                        .foregroundColor(FWColors.textMuted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 16)
            
            // All systems nominal
            HStack(spacing: 6) {
                Image(systemName: "waveform")
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.success)
                
                Text("All systems nominal")
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.success)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .background(FWColors.background)
        .overlay(
            Rectangle()
                .fill(FWColors.glassBorder)
                .frame(width: 1)
                .frame(maxWidth: .infinity, alignment: .trailing)
        )
    }
}

struct SidebarNavItem: View {
    let tab: SidebarTab
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Icon with background
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? tabColor.opacity(0.2) : Color.clear)
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: tab.icon)
                        .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? tabColor : FWColors.textMuted)
                }
                
                VStack(alignment: .leading, spacing: 1) {
                    Text(tab.rawValue)
                        .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(isSelected ? FWColors.textPrimary : FWColors.textMuted)
                    
                    Text(tab.subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(FWColors.textMuted.opacity(0.7))
                }
                
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? FWColors.glassBackground : (isHovered ? FWColors.glassBackground.opacity(0.5) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? tabColor.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
    
    private var tabColor: Color {
        switch tab {
        case .constellation: return FWColors.cyan
        case .debates: return FWColors.orange
        case .agents: return FWColors.violet
        case .memory: return FWColors.blue
        case .missions: return FWColors.gold
        case .vault: return FWColors.success
        case .analytics: return FWColors.purple
        case .settings: return FWColors.textMuted
        }
    }
}

// MARK: - Top Bar

struct TopBarView: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    
    var body: some View {
        HStack(spacing: 20) {
            // Search
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textMuted)
                
                TextField("Search agents, topics, or tasks...", text: $searchText)
                    .font(.system(size: 13))
                    .foregroundColor(FWColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(FWColors.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
            )
            .frame(width: 300)
            
            Spacer()
            
            // Stats
            HStack(spacing: 24) {
                TopBarStat(label: "System Health", value: "98%", color: FWColors.success)
                TopBarStat(label: "Active Agents", value: "127", color: FWColors.cyan)
                TopBarStat(label: "Debates Live", value: "14", color: FWColors.orange)
                TopBarStat(label: "Tasks Running", value: "23", color: FWColors.violet)
            }
            
            Spacer()
            
            // Hermes indicator
            HStack(spacing: 10) {
                Circle()
                    .fill(FWColors.cyan)
                    .frame(width: 8, height: 8)
                    .shadow(color: FWColors.cyan, radius: 4, x: 0, y: 0)
                
                VStack(alignment: .trailing, spacing: 1) {
                    Text("Hermes")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(FWColors.textSecondary)
                    Text("Chief Orchestrator")
                        .font(.system(size: 10))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Circle()
                    .fill(FWColors.cyan.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Image(systemName: "cpu")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.cyan)
                    )
            }
            
            // Close button
            Button(action: {}) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(FWColors.textMuted)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(FWColors.background)
        .overlay(
            Rectangle()
                .fill(FWColors.glassBorder)
                .frame(height: 1)
                .frame(maxHeight: .infinity, alignment: .bottom)
        )
    }
}

struct TopBarStat: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                
                Text(label)
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.textMuted)
            }
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
        }
    }
}

// MARK: - Bottom Bar

struct BottomBarView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        HStack(spacing: 16) {
            // Active Tasks
            BottomPanel(title: "ACTIVE TASKS", action: "View All") {
                VStack(spacing: 8) {
                    TaskRow(name: "Debate Moderation", detail: "AGI before 2032", progress: 0.78, color: .blue)
                    TaskRow(name: "Evidence Gathering", detail: "Quantum Computing", progress: 0.81, color: .cyan)
                    TaskRow(name: "Content Generation", detail: "Debate Summary", progress: 0.92, color: .green)
                    TaskRow(name: "Memory Consolidation", detail: "Agent Learnings", progress: 0.45, color: .yellow)
                }
            }
            .frame(width: 280)
            
            // System Activity
            BottomPanel(title: "SYSTEM ACTIVITY", action: "View All") {
                VStack(spacing: 12) {
                    // Activity wave
                    ActivityWave()
                        .frame(height: 60)
                    
                    HStack {
                        MetricMini(title: "Messages / min", value: "1,847")
                        MetricMini(title: "Tokens / min", value: "2.4M")
                        MetricMini(title: "Cost / min", value: "$0.87")
                        MetricMini(title: "Success Rate", value: "98.6%")
                    }
                }
            }
            .frame(width: 320)
            
            // Recent Events
            BottomPanel(title: "RECENT EVENTS", action: "View All") {
                VStack(alignment: .leading, spacing: 10) {
                    EventRow(icon: "person.badge.plus", text: "New agent 'Hypatia' created", time: "2m ago", color: .cyan)
                    EventRow(icon: "checkmark.circle", text: "Debate 'Elon Mars Colony' resolved", time: "5m ago", color: .green)
                    EventRow(icon: "archivebox", text: "Memory archived: 1.2K insights", time: "8m ago", color: .blue)
                    EventRow(icon: "star.fill", text: "New constellation node activated", time: "10m ago", color: .purple)
                }
            }
            .frame(width: 260)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(FWColors.background)
        .overlay(
            Rectangle()
                .fill(FWColors.glassBorder)
                .frame(height: 1)
                .frame(maxHeight: .infinity, alignment: .top)
        )
    }
}

struct BottomPanel<Content: View>: View {
    let title: String
    let action: String?
    let content: Content
    
    init(title: String, action: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.action = action
        self.content = content()
    }
    
    var body: some View {
        GlassCard(padding: 12, cornerRadius: 12, borderOpacity: 0.06) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text(title)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(FWColors.textMuted)
                        .tracking(0.5)
                    
                    Spacer()
                    
                    if let action = action {
                        Button(action) {}
                            .font(.system(size: 10))
                            .foregroundColor(FWColors.cyan)
                            .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.bottom, 10)
                
                content
                
                Spacer()
            }
        }
    }
}

// MARK: - Secondary Pages

struct MemoryView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        DashboardPage(title: "Memory", subtitle: "Recent system knowledge and debate events") {
            LazyVStack(spacing: 12) {
                ForEach(appState.systemEvents) { event in
                    GlassCard(padding: 14, cornerRadius: 10) {
                        HStack(spacing: 12) {
                            Image(systemName: "brain.head.profile")
                                .foregroundColor(FWColors.blue)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.text)
                                    .foregroundColor(FWColors.textPrimary)
                                Text(event.time)
                                    .font(.caption)
                                    .foregroundColor(FWColors.textMuted)
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
    }
}

struct MissionsView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        DashboardPage(title: "Missions", subtitle: "Active agent work queue") {
            LazyVStack(spacing: 12) {
                ForEach(appState.activeTasks) { task in
                    GlassCard(padding: 16, cornerRadius: 10) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(task.name)
                                    .font(.headline)
                                    .foregroundColor(FWColors.textPrimary)
                                Spacer()
                                Text("\(Int(task.progress * 100))%")
                                    .font(.caption.bold())
                                    .foregroundColor(task.color)
                            }
                            Text(task.detail)
                                .font(.caption)
                                .foregroundColor(FWColors.textMuted)
                            ProgressView(value: task.progress)
                                .tint(task.color)
                        }
                    }
                }
            }
        }
    }
}

struct VaultView: View {
    var body: some View {
        DashboardPage(title: "Vault", subtitle: "Credential and secure storage status") {
            GlassCard(padding: 18, cornerRadius: 10) {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Environment-backed secrets", systemImage: "key.fill")
                        .foregroundColor(FWColors.gold)
                    Text("Supabase and provider keys are read from process environment unless entered in Settings for the current session.")
                        .foregroundColor(FWColors.textMuted)
                    Label("No local keychain persistence is configured yet", systemImage: "lock.shield")
                        .foregroundColor(FWColors.warning)
                }
            }
        }
    }
}

struct AnalyticsView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        DashboardPage(title: "Analytics", subtitle: "Live throughput and reliability") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                AnalyticsTile(title: "Messages / min", value: "\(appState.messagesPerMinute)", color: FWColors.cyan)
                AnalyticsTile(title: "Tokens / min", value: appState.tokensPerMinute, color: FWColors.violet)
                AnalyticsTile(title: "Cost / min", value: appState.costPerMinute, color: FWColors.gold)
                AnalyticsTile(title: "Success Rate", value: appState.successRate, color: FWColors.success)
            }
        }
    }
}

struct DashboardPage<Content: View>: View {
    let title: String
    let subtitle: String
    let content: Content
    
    init(title: String, subtitle: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(FWColors.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textMuted)
                }
                content
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
}

struct AnalyticsTile: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        GlassCard(padding: 18, cornerRadius: 10) {
            VStack(alignment: .leading, spacing: 8) {
                Text(value)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(color)
                Text(title)
                    .font(.caption)
                    .foregroundColor(FWColors.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
