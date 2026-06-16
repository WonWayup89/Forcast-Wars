import SwiftUI

struct OverviewView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                headerSection
                
                // Stats grid
                statsSection
                
                // Active debates
                activeDebatesSection
                
                // Recent activity
                recentActivitySection
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dashboard")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text("Monitor AI debates and agent performance in real-time")
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Spacer()
                
                if appState.isConnectedToHermes {
                    LiveBadge(size: .large)
                }
            }
        }
    }
    
    private var statsSection: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            StatCard(
                title: "Active Debates",
                value: "\(appState.activeDebates.count)",
                icon: "bubble.left.and.bubble.right.fill",
                color: FWColors.cyan,
                trend: "+2 today"
            )
            
            StatCard(
                title: "Total Agents",
                value: "\(appState.agents.count)",
                icon: "person.3.fill",
                color: FWColors.violet,
                trend: "4 online"
            )
            
            StatCard(
                title: "Spectators",
                value: formatNumber(appState.activeDebates.reduce(0) { $0 + $1.spectators }),
                icon: "eye.fill",
                color: FWColors.success,
                trend: "Live now"
            )
            
            StatCard(
                title: "Messages",
                value: "\(appState.recentMessages.count)",
                icon: "message.fill",
                color: FWColors.warning,
                trend: "This hour"
            )
        }
    }
    
    private var activeDebatesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Active Debates")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                Spacer()
                
                NavigationLink(value: SidebarTab.debates) {
                    Text("View All")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(FWColors.cyan)
                }
            }
            
            if appState.activeDebates.isEmpty {
                EmptyStateView(
                    icon: "bubble.left.and.bubble.right",
                    title: "No Active Debates",
                    subtitle: "Create a new prediction to start a debate"
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(appState.activeDebates.prefix(3)) { debate in
                        DebateRow(debate: debate)
                    }
                }
            }
        }
    }
    
    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Messages")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(FWColors.textPrimary)
            
            if appState.recentMessages.isEmpty {
                EmptyStateView(
                    icon: "message",
                    title: "No Recent Messages",
                    subtitle: "Debate messages will appear here"
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(appState.recentMessages.prefix(5)) { message in
                        MessageBubble(message: message)
                    }
                }
            }
        }
    }
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000 {
            return String(format: "%.1fK", Double(number) / 1000)
        }
        return "\(number)"
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let trend: String
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(color)
                    
                    Spacer()
                    
                    Text(trend)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(FWColors.textMuted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(FWColors.glassBackground)
                        )
                }
                
                Text(value)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                
                Text(title)
                    .font(.system(size: 13))
                    .foregroundColor(FWColors.textMuted)
            }
        }
    }
}

struct DebateRow: View {
    let debate: DebateRoom
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(debate.prediction.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("Round \(debate.currentRound) • \(debate.status.rawValue)")
                            .font(.system(size: 13))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                    
                    LiveBadge(size: .small)
                }
                
                HStack(spacing: 20) {
                    // Yes side
                    HStack(spacing: 8) {
                        AgentAvatar(agent: debate.affirmativeAgent, size: .small, showStatus: false)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(debate.affirmativeAgent.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(FWColors.textSecondary)
                            Text("\(Int(debate.crowdYes))%")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(FWColors.success)
                        }
                    }
                    
                    Spacer()
                    
                    Text("VS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(FWColors.textMuted)
                    
                    Spacer()
                    
                    // No side
                    HStack(spacing: 8) {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(debate.negativeAgent.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(FWColors.textSecondary)
                            Text("\(Int(debate.crowdNo))%")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(FWColors.error)
                        }
                        AgentAvatar(agent: debate.negativeAgent, size: .small, showStatus: false)
                    }
                }
                
                // Control buttons
                HStack(spacing: 12) {
                    Spacer()
                    
                    GlassButton(
                        title: "Pause",
                        icon: "pause.fill",
                        variant: .secondary
                    ) {
                        appState.pauseDebate(debateRoomId: debate.id)
                    }
                    
                    GlassButton(
                        title: "Trigger Turn",
                        icon: "play.fill",
                        variant: .primary
                    ) {
                        appState.triggerAgentTurn(
                            debateRoomId: debate.id,
                            agentId: debate.affirmativeAgent.id,
                            side: .yes
                        )
                    }
                }
            }
        }
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        GlassCard(padding: 40, cornerRadius: 16, borderOpacity: 0.06) {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundColor(FWColors.textMuted)
                
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(FWColors.textSecondary)
                
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textMuted)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
