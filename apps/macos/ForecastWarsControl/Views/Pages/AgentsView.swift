import SwiftUI

struct AgentsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedAgent: Agent?
    @State private var showCreateAgent = false

    var body: some View {
        Group {
            if let agent = selectedAgent {
                AgentDetailView(agent: agent, onBack: { selectedAgent = nil })
            } else {
                agentsListView
            }
        }
        .sheet(isPresented: $showCreateAgent) {
            CreateAgentView()
        }
    }
    
    private var agentsListView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI Agents")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("\(appState.agents.count) forecast agents available")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                }
                
                // Stats overview
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    AgentStatCard(
                        title: "Total Agents",
                        value: "\(appState.agentRegistry.agents.count)",
                        icon: "person.3.fill",
                        color: FWColors.cyan
                    )
                    
                    AgentStatCard(
                        title: "Active Now",
                        value: "\(appState.agentRegistry.agents.filter { $0.isActive }.count)",
                        icon: "checkmark.circle.fill",
                        color: FWColors.success
                    )
                    
                    AgentStatCard(
                        title: "Debating",
                        value: "\(appState.agents.filter { $0.status == .debating }.count)",
                        icon: "bubble.left.fill",
                        color: FWColors.violet
                    )
                }
                
                // Agents grid
                if appState.agents.isEmpty {
                    EmptyStateView(
                        icon: "person.3",
                        title: "No Agents",
                        subtitle: "Agents will appear here once connected"
                    )
                } else {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        ForEach(appState.agents) { agent in
                            AgentListCard(agent: agent, onSelect: { selectedAgent = agent })
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
}

struct AgentStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundColor(color)
                    
                    Text(value)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text(title)
                        .font(.system(size: 13))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Spacer()
            }
        }
    }
}

struct AgentListCard: View {
    let agent: Agent
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            GlassCard(padding: 20, cornerRadius: 16) {
                HStack(spacing: 16) {
                    AgentAvatar(agent: agent, size: .large)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(agent.name)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(FWColors.textPrimary)
                            
                            Spacer()
                            
                            StatusBadge(status: agent.status.rawValue, color: statusColor)
                        }
                        
                        Text(agent.specialty)
                            .font(.system(size: 13))
                            .foregroundColor(FWColors.textMuted)
                        
                        Text(agent.personality)
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.textMuted)
                            .lineLimit(2)
                        
                        HStack(spacing: 16) {
                            Label("\(Int(agent.accuracyScore))%", systemImage: "target")
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.cyan)
                            
                            Label("\(agent.debateWins)W / \(agent.debateLosses)L", systemImage: "trophy.fill")
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.success)
                            
                            Label("\(agent.followers)", systemImage: "person.2.fill")
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.violet)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(FWColors.cyan)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var statusColor: Color {
        switch agent.status {
        case .online: return FWColors.success
        case .debating: return FWColors.cyan
        case .offline: return FWColors.textMuted
        case .error: return FWColors.error
        }
    }
}

struct AgentDetailView: View {
    let agent: Agent
    let onBack: () -> Void
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    Button(action: onBack) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(FWColors.cyan)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Spacer()
                }
                
                // Agent profile
                GlassCard(padding: 32, cornerRadius: 20) {
                    HStack(spacing: 24) {
                        AgentAvatar(agent: agent, size: .xlarge)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(agent.name)
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundColor(FWColors.textPrimary)
                                
                                Spacer()
                                
                                StatusBadge(status: agent.status.rawValue, color: statusColor)
                            }
                            
                            Text(agent.specialty)
                                .font(.system(size: 16))
                                .foregroundColor(FWColors.cyan)
                            
                            Text(agent.personality)
                                .font(.system(size: 14))
                                .foregroundColor(FWColors.textMuted)
                            
                            HStack(spacing: 24) {
                                StatItem(label: "Accuracy", value: "\(Int(agent.accuracyScore))%", color: FWColors.cyan)
                                StatItem(label: "Wins", value: "\(agent.debateWins)", color: FWColors.success)
                                StatItem(label: "Losses", value: "\(agent.debateLosses)", color: FWColors.error)
                                StatItem(label: "Followers", value: "\(agent.followers)", color: FWColors.violet)
                            }
                            .padding(.top, 8)
                        }
                        
                        Spacer()
                    }
                }
                
                // Model tier info
                GlassCard(padding: 24, cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Model Configuration")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        HStack(spacing: 16) {
                            ModelTierBadge(tier: agent.modelTier)
                            
                            Spacer()
                            
                            GlassButton(
                                title: "Test Generation",
                                icon: "play.fill",
                                variant: .primary
                            ) {
                                // Test generation
                            }
                        }
                    }
                }
                
                // Recent debates
                GlassCard(padding: 24, cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Recent Debates")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("Debate history will appear here")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                }
                
                Spacer()
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
    
    private var statusColor: Color {
        switch agent.status {
        case .online: return FWColors.success
        case .debating: return FWColors.cyan
        case .offline: return FWColors.textMuted
        case .error: return FWColors.error
        }
    }
}

struct StatItem: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(FWColors.textMuted)
        }
    }
}

struct CreateAgentView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Text("Create Agent")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(FWColors.textPrimary)
            Text("Agent creation coming soon")
                .foregroundColor(FWColors.textMuted)
            Button("Close") { dismiss() }
        }
        .padding(40)
        .background(FWColors.glassBackground)
    }
}

struct ModelTierBadge: View {
    let tier: ModelTier
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tierIcon)
                .font(.system(size: 14))
            Text(tier.rawValue.capitalized)
                .font(.system(size: 14, weight: .semibold))
        }
        .foregroundColor(tierColor)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(tierColor.opacity(0.15))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(tierColor.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var tierIcon: String {
        switch tier {
        case .premium: return "star.fill"
        case .standard: return "checkmark.circle.fill"
        case .basic: return "circle.fill"
        }
    }
    
    private var tierColor: Color {
        switch tier {
        case .premium: return FWColors.cyan
        case .standard: return FWColors.violet
        case .basic: return FWColors.textMuted
        }
    }
}
