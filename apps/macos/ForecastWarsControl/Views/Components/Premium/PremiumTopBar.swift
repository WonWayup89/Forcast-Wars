import SwiftUI

// MARK: - Premium Top Bar

struct PremiumTopBar: View {
    @EnvironmentObject var appState: AppState
    @Binding var searchText: String
    let onSearchSubmit: () -> Void
    let onSystemHealthTap: () -> Void
    let onAgentsTap: () -> Void
    let onDebatesTap: () -> Void
    let onTasksTap: () -> Void
    
    var body: some View {
        HStack(spacing: 18) {
            // Logo section
            LogoSection()
            
            // Search bar
            SearchBar(text: $searchText, onSubmit: onSearchSubmit)
            
            Spacer()
            
            // Status cards
            StatusCardPremium(
                title: "System Health",
                value: "\(appState.systemHealth)%",
                color: appState.systemHealth > 95 ? .green : .orange,
                icon: "heart.fill",
                onTap: onSystemHealthTap
            )
            
            StatusCardPremium(
                title: "Active Agents",
                value: "\(appState.agentCount)",
                color: .blue,
                icon: "person.3.fill",
                onTap: onAgentsTap
            )
            
            StatusCardPremium(
                title: "Debates Live",
                value: "\(appState.debatesLive)",
                color: .purple,
                icon: "bubble.left.and.bubble.right.fill",
                onTap: onDebatesTap
            )
            
            StatusCardPremium(
                title: "Tasks Running",
                value: "\(appState.tasksRunning)",
                color: .orange,
                icon: "checklist",
                onTap: onTasksTap
            )
            
            // Hermes orchestrator
            HERMESOrchestratorView()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(
            ZStack {
                // Glass background
                Color.black.opacity(0.45)
                
                // Top highlight
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.05),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        )
        .overlay(
            // Bottom border
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
                .frame(maxHeight: .infinity, alignment: .bottom)
        )
    }
}

// MARK: - Logo Section

struct LogoSection: View {
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.cyan.opacity(0.3), Color.blue.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 42, height: 42)
                    .shadow(color: Color.cyan.opacity(0.3), radius: 10)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Arkhe AgentOS")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("The Constellation")
                    .font(.system(size: 11))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.cyan.opacity(0.8), Color.white.opacity(0.6)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
        }
    }
}

// MARK: - Search Bar

struct SearchBar: View {
    @Binding var text: String
    let onSubmit: () -> Void
    
    @State private var isFocused: Bool = false
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isFocused ? Color.cyan : Color.white.opacity(0.45))
            
            TextField("Search agents, topics, or tasks...", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundColor(.white)
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(width: 360, height: 38)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(
                    isFocused ? Color.cyan.opacity(0.5) : Color.white.opacity(0.08),
                    lineWidth: 1
                )
        )
        .shadow(
            color: isFocused ? Color.cyan.opacity(0.2) : Color.clear,
            radius: 8
        )
        .onTapGesture {
            isFocused = true
        }
        .onSubmit {
            onSubmit()
            isFocused = false
        }
    }
}

// MARK: - HERMES Orchestrator View

struct HERMESOrchestratorView: View {
    @State private var isHovered: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                // Glow background
                Circle()
                    .fill(Color.blue.opacity(0.25))
                    .frame(width: 42, height: 42)
                    .shadow(color: Color.cyan.opacity(0.4), radius: isHovered ? 15 : 8)
                    .scaleEffect(pulseScale)
                
                // Icon
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 18))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            
            VStack(alignment: .leading, spacing: 1) {
                Text("Hermes")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                
                Text("Chief Orchestrator")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .onAppear {
            withAnimation(
                .easeInOut(duration: 2)
                .repeatForever(autoreverses: true)
            ) {
                pulseScale = 1.05
            }
        }
    }
}

// MARK: - Premium Sidebar

struct PremiumSidebar: View {
    @Binding var selectedTab: String
    let onLaunchDebate: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            // Navigation items
            SidebarItemPremium(
                icon: "sparkles",
                title: "Constellation",
                subtitle: "Live Overview",
                isActive: selectedTab == "Constellation",
                accentColor: .cyan,
                badgeCount: nil
            ) {
                selectedTab = "Constellation"
            }
            
            SidebarItemPremium(
                icon: "bubble.left.and.bubble.right",
                title: "Debates",
                subtitle: "Active Wars",
                isActive: selectedTab == "Debates",
                accentColor: .orange,
                badgeCount: 3
            ) {
                selectedTab = "Debates"
            }
            
            // Launch Debate button
            LaunchDebateButton(action: onLaunchDebate)
            
            SidebarItemPremium(
                icon: "person.3",
                title: "Agents",
                subtitle: "All Agents",
                isActive: selectedTab == "Agents",
                accentColor: .blue,
                badgeCount: nil
            ) {
                selectedTab = "Agents"
            }
            
            SidebarItemPremium(
                icon: "brain",
                title: "Memory",
                subtitle: "Knowledge Core",
                isActive: selectedTab == "Memory",
                accentColor: .purple,
                badgeCount: nil
            ) {
                selectedTab = "Memory"
            }
            
            SidebarItemPremium(
                icon: "shield",
                title: "Missions",
                subtitle: "Active Tasks",
                isActive: selectedTab == "Missions",
                accentColor: .green,
                badgeCount: nil
            ) {
                selectedTab = "Missions"
            }
            
            SidebarItemPremium(
                icon: "lock.doc",
                title: "Vault",
                subtitle: "Secure Storage",
                isActive: selectedTab == "Vault",
                accentColor: .pink,
                badgeCount: nil
            ) {
                selectedTab = "Vault"
            }
            
            SidebarItemPremium(
                icon: "chart.xyaxis.line",
                title: "Analytics",
                subtitle: "System Insights",
                isActive: selectedTab == "Analytics",
                accentColor: .yellow,
                badgeCount: nil
            ) {
                selectedTab = "Analytics"
            }
            
            SidebarItemPremium(
                icon: "gear",
                title: "Settings",
                subtitle: "Configuration",
                isActive: selectedTab == "Settings",
                accentColor: .gray,
                badgeCount: nil
            ) {
                selectedTab = "Settings"
            }
            
            Spacer()
            
            // Agent OS Status
            AgentOSStatusCard()
        }
        .padding(10)
        .frame(width: 190)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black.opacity(0.42))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }
}

// MARK: - Launch Debate Button

struct LaunchDebateButton: View {
    let action: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 16))
                
                Text("Launch Debate")
                    .font(.system(size: 14, weight: .medium))
                
                Spacer()
            }
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [
                                isHovered ? Color.cyan : Color(hex: "#22d3ee"),
                                isHovered ? Color.purple : Color(hex: "#8b5cf6")
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(
                        color: Color.cyan.opacity(isHovered ? 0.5 : 0.3),
                        radius: isHovered ? 15 : 8
                    )
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Agent OS Status Card

struct AgentOSStatusCard: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 12) {
            Text("AGENT OS")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.cyan, .white.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .tracking(1)
            
            // Status indicator
            ZStack {
                Circle()
                    .fill(appState.agentOSStatus.color.opacity(0.2))
                    .frame(width: 88, height: 88)
                    .shadow(color: appState.agentOSStatus.color.opacity(0.4), radius: 18)
                
                Circle()
                    .stroke(appState.agentOSStatus.color.opacity(0.3), lineWidth: 2)
                    .frame(width: 80, height: 80)
                
                Image(systemName: "cpu.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [appState.agentOSStatus.color, .white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            
            Text("Running \(appState.agentCount) agents locally with 7 AI providers")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 8)
            
            Text(appState.agentOSStatus.rawValue)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(appState.agentOSStatus.color)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.045))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

// MARK: - Preview

#Preview("Premium Top Bar & Sidebar") {
    ZStack {
        Color(hex: "#020817").ignoresSafeArea()
        
        VStack(spacing: 20) {
            PremiumTopBar(
                searchText: .constant(""),
                onSearchSubmit: {},
                onSystemHealthTap: {},
                onAgentsTap: {},
                onDebatesTap: {},
                onTasksTap: {}
            )
            .environmentObject(AppState())
            
            PremiumSidebar(
                selectedTab: .constant("Constellation"),
                onLaunchDebate: {}
            )
            .environmentObject(AppState())
            .frame(height: 600)
        }
        .padding(40)
    }
}
