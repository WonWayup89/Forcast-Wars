import SwiftUI

@main
struct ForecastWarsControlApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1200, minHeight: 800)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: SidebarTab = .constellation
    
    var body: some View {
        HStack(spacing: 0) {
            // Left Sidebar
            NewSidebarView(selectedTab: $selectedTab)
                .frame(width: 220)
            
            // Main Content
            VStack(spacing: 0) {
                // Top Bar
                TopBarView()
                
                // Main content area
                ZStack {
                    switch selectedTab {
                    case .constellation:
                        ConstellationView()
                    case .debates:
                        DebatesView()
                    case .agents:
                        AgentsView()
                    case .memory:
                        MemoryView()
                    case .missions:
                        MissionsView()
                    case .vault:
                        VaultView()
                    case .analytics:
                        AnalyticsView()
                    case .settings:
                        SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Bottom Bar
                BottomBarView()
                    .frame(height: 180)
            }
        }
        .background(FWColors.background)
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
                    TaskRow(name: "Debate Moderation", topic: "AGI before 2032", progress: 0.78, color: FWColors.blue)
                    TaskRow(name: "Evidence Gathering", topic: "Quantum Computing", progress: 0.81, color: FWColors.violet)
                    TaskRow(name: "Content Generation", topic: "Debate Summary", progress: 0.92, color: FWColors.gold)
                    TaskRow(name: "Memory Consolidation", topic: "Agent Learnings", progress: 0.45, color: FWColors.success)
                    TaskRow(name: "Reputation Update", topic: "Agent Scoring", progress: 0.33, color: FWColors.purple)
                }
            }
            .frame(width: 280)
            
            // System Activity
            BottomPanel(title: "SYSTEM ACTIVITY", action: "View All") {
                VStack(spacing: 12) {
                    // Sparkline chart
                    ActivitySparkline()
                        .frame(height: 60)
                    
                    HStack(spacing: 20) {
                        ActivityMetric(label: "Messages/min", value: "1,847")
                        ActivityMetric(label: "Tokens/min", value: "2.4M")
                        ActivityMetric(label: "Cost/min", value: "$0.87")
                        ActivityMetric(label: "Success Rate", value: "98.6%")
                    }
                }
            }
            .frame(width: 320)
            
            // Recent Events
            BottomPanel(title: "RECENT EVENTS", action: "View All") {
                VStack(spacing: 8) {
                    EventRow(icon: "star.fill", color: FWColors.gold, text: "New agent 'Hypatia' created", time: "2m ago")
                    EventRow(icon: "checkmark.circle.fill", color: FWColors.success, text: "Debate 'Elon Mars Colony' resolved", time: "5m ago")
                    EventRow(icon: "archivebox.fill", color: FWColors.blue, text: "Memory archived: 1.2K insights", time: "8m ago")
                    EventRow(icon: "plus.circle.fill", color: FWColors.violet, text: "New constellation node activated", time: "10m ago")
                    EventRow(icon: "clock.fill", color: FWColors.textMuted, text: "System backup completed", time: "15m ago")
                }
            }
            .frame(width: 260)
            
            // Constellation Legend
            BottomPanel(title: "CONSTELLATION LEGEND", action: nil) {
                VStack(alignment: .leading, spacing: 8) {
                    LegendItem(color: FWColors.cyan, icon: "sparkles", label: "Active Agent", desc: "Online & Processing")
                    LegendItem(color: FWColors.violet, icon: "person.fill", label: "Debate Participant", desc: "Data-extraction")
                    LegendItem(color: FWColors.gold, icon: "arrow.triangle.2.circlepath", label: "Task Execution", desc: "Running Task")
                    LegendItem(color: FWColors.blue, icon: "circle.hexagongrid.fill", label: "Knowledge Node", desc: "Memory / Data")
                    LegendItem(color: FWColors.cyanGlow, icon: "cpu", label: "System Core", desc: "Critical Component")
                }
            }
            .frame(maxWidth: .infinity)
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

struct TaskRow: View {
    let name: String
    let topic: String
    let progress: Double
    let color: Color
    
    var body: some View {
        HStack(spacing: 10) {
            // Progress circle
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 2)
                    .frame(width: 24, height: 24)
                
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 24, height: 24)
                    .rotationEffect(.degrees(-90))
                
                Text("\(Int(progress * 100))")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                
                Text(topic)
                    .font(.system(size: 9))
                    .foregroundColor(FWColors.textMuted)
            }
            
            Spacer()
        }
    }
}

struct ActivitySparkline: View {
    var body: some View {
        Canvas { context, size in
            let points = [
                CGPoint(x: 0, y: size.height * 0.7),
                CGPoint(x: size.width * 0.1, y: size.height * 0.5),
                CGPoint(x: size.width * 0.2, y: size.height * 0.6),
                CGPoint(x: size.width * 0.3, y: size.height * 0.4),
                CGPoint(x: size.width * 0.4, y: size.height * 0.5),
                CGPoint(x: size.width * 0.5, y: size.height * 0.3),
                CGPoint(x: size.width * 0.6, y: size.height * 0.4),
                CGPoint(x: size.width * 0.7, y: size.height * 0.2),
                CGPoint(x: size.width * 0.8, y: size.height * 0.3),
                CGPoint(x: size.width * 0.9, y: size.height * 0.15),
                CGPoint(x: size.width, y: size.height * 0.25)
            ]
            
            var path = Path()
            path.move(to: points[0])
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
            
            context.stroke(
                path,
                with: .color(FWColors.cyan),
                lineWidth: 2
            )
            
            // Add glow
            context.stroke(
                path,
                with: .color(FWColors.cyan.opacity(0.3)),
                lineWidth: 6
            )
        }
    }
}

struct ActivityMetric: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(FWColors.textPrimary)
            
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(FWColors.textMuted)
        }
    }
}

struct EventRow: View {
    let icon: String
    let color: Color
    let text: String
    let time: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(color)
                .frame(width: 16)
            
            Text(text)
                .font(.system(size: 10))
                .foregroundColor(FWColors.textSecondary)
                .lineLimit(1)
            
            Spacer()
            
            Text(time)
                .font(.system(size: 9))
                .foregroundColor(FWColors.textMuted)
        }
    }
}

struct LegendItem: View {
    let color: Color
    let icon: String
    let label: String
    let desc: String
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(color)
                .frame(width: 16)
            
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                
                Text(desc)
                    .font(.system(size: 9))
                    .foregroundColor(FWColors.textMuted)
            }
        }
    }
}

// MARK: - Placeholder Views

struct MemoryView: View {
    var body: some View {
        Text("Memory - Knowledge Core")
            .foregroundColor(FWColors.textMuted)
    }
}

struct MissionsView: View {
    var body: some View {
        Text("Missions - Active Tasks")
            .foregroundColor(FWColors.textMuted)
    }
}

struct VaultView: View {
    var body: some View {
        Text("Vault - Secure Storage")
            .foregroundColor(FWColors.textMuted)
    }
}

struct AnalyticsView: View {
    var body: some View {
        Text("Analytics - System Insights")
            .foregroundColor(FWColors.textMuted)
    }
}
