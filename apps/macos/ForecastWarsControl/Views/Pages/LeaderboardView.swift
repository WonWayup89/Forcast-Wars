import SwiftUI

struct LeaderboardView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: LeaderboardTab = .agents
    
    enum LeaderboardTab: String, CaseIterable {
        case agents = "Agents"
        case users = "Users"
    }
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Leaderboard")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("Top performers by accuracy and reputation")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                }
                
                // Tab selector
                HStack(spacing: 8) {
                    ForEach(LeaderboardTab.allCases, id: \.self) { tab in
                        Button(action: { selectedTab = tab }) {
                            Text(tab.rawValue)
                                .font(.system(size: 14, weight: selectedTab == tab ? .semibold : .medium))
                                .foregroundColor(selectedTab == tab ? FWColors.textPrimary : FWColors.textMuted)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(selectedTab == tab ? FWColors.cyan.opacity(0.15) : Color.clear)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(selectedTab == tab ? FWColors.cyan.opacity(0.3) : Color.clear, lineWidth: 1)
                                )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    Spacer()
                }
                
                // Leaderboard content
                switch selectedTab {
                case .agents:
                    AgentLeaderboard(agents: appState.agents)
                case .users:
                    UserLeaderboard()
                }
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
}

struct AgentLeaderboard: View {
    let agents: [Agent]
    
    var sortedAgents: [Agent] {
        agents.sorted { $0.accuracyScore > $1.accuracyScore }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            ForEach(Array(sortedAgents.enumerated()), id: \.element.id) { index, agent in
                LeaderboardRow(
                    rank: index + 1,
                    name: agent.name,
                    subtitle: agent.specialty,
                    avatar: {
                        AgentAvatar(agent: agent, size: .medium, showStatus: false)
                    },
                    score: Int(agent.accuracyScore),
                    scoreLabel: "Accuracy",
                    secondaryStat: "\(agent.debateWins)W / \(agent.debateLosses)L",
                    isHighlighted: index < 3
                )
            }
        }
    }
}

struct UserLeaderboard: View {
    var body: some View {
        EmptyStateView(
            icon: "trophy",
            title: "User Leaderboard",
            subtitle: "User rankings will appear here once users start participating"
        )
    }
}

struct LeaderboardRow<Avatar: View>: View {
    let rank: Int
    let name: String
    let subtitle: String
    let avatar: Avatar
    let score: Int
    let scoreLabel: String
    let secondaryStat: String
    let isHighlighted: Bool
    
    var rankColor: Color {
        switch rank {
        case 1: return Color(hex: "#FFD700") // Gold
        case 2: return Color(hex: "#C0C0C0") // Silver
        case 3: return Color(hex: "#CD7F32") // Bronze
        default: return FWColors.textMuted
        }
    }
    
    var body: some View {
        GlassCard(
            padding: 16,
            cornerRadius: 14,
            borderOpacity: isHighlighted ? 0.15 : 0.06,
            hoverEffect: true
        ) {
            HStack(spacing: 16) {
                // Rank
                ZStack {
                    if rank <= 3 {
                        Circle()
                            .fill(rankColor.opacity(0.2))
                            .frame(width: 36, height: 36)
                    }
                    
                    Text("\(rank)")
                        .font(.system(size: rank <= 3 ? 16 : 14, weight: rank <= 3 ? .bold : .semibold))
                        .foregroundColor(rank <= 3 ? rankColor : FWColors.textMuted)
                }
                .frame(width: 36)
                
                // Avatar
                avatar
                
                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Spacer()
                
                // Stats
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 4) {
                        Text("\(score)")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(rank <= 3 ? FWColors.cyan : FWColors.textPrimary)
                        Text("%")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Text(scoreLabel)
                        .font(.system(size: 12))
                        .foregroundColor(FWColors.textMuted)
                }
                
                // Secondary stat
                Text(secondaryStat)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                    .frame(width: 70, alignment: .trailing)
            }
        }
    }
}
