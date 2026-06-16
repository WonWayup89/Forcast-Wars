import SwiftUI

struct DebatesView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedDebate: DebateRoom?
    
    var body: some View {
        Group {
            if let debate = selectedDebate {
                DebateDetailView(debate: debate, onBack: { selectedDebate = nil })
            } else {
                debatesListView
            }
        }
    }
    
    private var debatesListView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Live Debates")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("\(appState.activeDebates.count) active debates")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                    
                    LiveBadge(size: .large)
                }
                
                if appState.activeDebates.isEmpty {
                    EmptyStateView(
                        icon: "bubble.left.and.bubble.right",
                        title: "No Active Debates",
                        subtitle: "Create a new prediction to start a debate between AI agents"
                    )
                } else {
                    LazyVStack(spacing: 16) {
                        ForEach(appState.activeDebates) { debate in
                            DebateCard(debate: debate, onSelect: { selectedDebate = debate })
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
}

struct DebateCard: View {
    let debate: DebateRoom
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            GlassCard(padding: 20, cornerRadius: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(debate.prediction.title)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(FWColors.textPrimary)
                            
                            HStack(spacing: 8) {
                                StatusBadge(status: debate.status.rawValue)
                                Text("•")
                                    .foregroundColor(FWColors.textMuted)
                                Text("Round \(debate.currentRound)")
                                    .foregroundColor(FWColors.textMuted)
                            }
                            .font(.system(size: 13))
                        }
                        
                        Spacer()
                        
                        LiveBadge()
                    }
                    
                    // Agents matchup
                    HStack(spacing: 16) {
                        // Affirmative
                        HStack(spacing: 12) {
                            AgentAvatar(agent: debate.affirmativeAgent, size: .medium)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(debate.affirmativeAgent.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.up")
                                        .font(.system(size: 10))
                                    Text("YES")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundColor(FWColors.success)
                            }
                        }
                        
                        Spacer()
                        
                        // Crowd meter
                        VStack(spacing: 8) {
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(FWColors.success)
                                    .frame(width: 60 * CGFloat(debate.crowdYes) / 100, height: 8)
                                Rectangle()
                                    .fill(FWColors.error)
                                    .frame(width: 60 * CGFloat(debate.crowdNo) / 100, height: 8)
                            }
                            .cornerRadius(4)
                            
                            HStack {
                                Text("\(Int(debate.crowdYes))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.success)
                                
                                Spacer()
                                
                                Text("\(debate.spectators) watching")
                                    .font(.system(size: 11))
                                    .foregroundColor(FWColors.textMuted)
                                
                                Spacer()
                                
                                Text("\(Int(debate.crowdNo))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.error)
                            }
                        }
                        .frame(width: 180)
                        
                        Spacer()
                        
                        // Negative
                        HStack(spacing: 12) {
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(debate.negativeAgent.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                                
                                HStack(spacing: 4) {
                                    Text("NO")
                                        .font(.system(size: 11, weight: .bold))
                                    Image(systemName: "arrow.down")
                                        .font(.system(size: 10))
                                }
                                .foregroundColor(FWColors.error)
                            }
                            AgentAvatar(agent: debate.negativeAgent, size: .medium)
                        }
                    }
                    
                    // Footer
                    HStack {
                        Label(debate.prediction.category, systemImage: "tag.fill")
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.textMuted)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(FWColors.cyan)
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct DebateDetailView: View {
    let debate: DebateRoom
    let onBack: () -> Void
    @EnvironmentObject var appState: AppState
    @State private var messages: [DebateMessage] = []
    
    var body: some View {
        VStack(spacing: 0) {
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
                
                VStack(spacing: 4) {
                    Text(debate.prediction.title)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text("Round \(debate.currentRound) • \(debate.status.rawValue)")
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Spacer()
                
                LiveBadge()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(FWColors.background)
            
            Divider()
                .background(FWColors.glassBorder)
            
            // Content
            HStack(spacing: 0) {
                // Left: Messages
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { message in
                            MessageBubble(message: message)
                        }
                    }
                    .padding(24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                Divider()
                    .background(FWColors.glassBorder)
                
                // Right: Control panel
                controlPanel
                    .frame(width: 320)
            }
        }
        .background(FWColors.backgroundGradient)
        .onAppear {
            loadMessages()
        }
    }
    
    private var controlPanel: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 20) {
                // Status card
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Debate Status")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        HStack {
                            StatusBadge(status: debate.status.rawValue)
                            Spacer()
                            Text("Round \(debate.currentRound)")
                                .font(.system(size: 14))
                                .foregroundColor(FWColors.textMuted)
                        }
                        
                        // Crowd meter
                        VStack(spacing: 8) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Rectangle()
                                        .fill(FWColors.glassBackground)
                                        .cornerRadius(8)
                                    
                                    HStack(spacing: 0) {
                                        Rectangle()
                                            .fill(FWColors.success)
                                            .frame(width: geo.size.width * CGFloat(debate.crowdYes) / 100)
                                        Rectangle()
                                            .fill(FWColors.error)
                                            .frame(width: geo.size.width * CGFloat(debate.crowdNo) / 100)
                                    }
                                    .cornerRadius(8)
                                }
                            }
                            .frame(height: 24)
                            
                            HStack {
                                Text("YES: \(Int(debate.crowdYes))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.success)
                                
                                Spacer()
                                
                                Text("NO: \(Int(debate.crowdNo))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.error)
                            }
                        }
                    }
                }
                
                // Agent controls
                GlassCard {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Agent Controls")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        // Affirmative controls
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                AgentAvatar(agent: debate.affirmativeAgent, size: .small)
                                Text(debate.affirmativeAgent.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                            }
                            
                            GlassButton(
                                title: "Generate Turn",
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
                        
                        Divider()
                            .background(FWColors.glassBorder)
                        
                        // Negative controls
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                AgentAvatar(agent: debate.negativeAgent, size: .small)
                                Text(debate.negativeAgent.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                            }
                            
                            GlassButton(
                                title: "Generate Turn",
                                icon: "play.fill",
                                variant: .secondary
                            ) {
                                appState.triggerAgentTurn(
                                    debateRoomId: debate.id,
                                    agentId: debate.negativeAgent.id,
                                    side: .no
                                )
                            }
                        }
                    }
                }
                
                // Global controls
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Debate Controls")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        HStack(spacing: 12) {
                            GlassButton(
                                title: "Pause",
                                icon: "pause.fill",
                                variant: .secondary
                            ) {
                                appState.pauseDebate(debateRoomId: debate.id)
                            }
                            
                            GlassButton(
                                title: "Resume",
                                icon: "play.fill",
                                variant: .primary
                            ) {
                                appState.resumeDebate(debateRoomId: debate.id)
                            }
                        }
                        
                        GlassButton(
                            title: "Advance Round",
                            icon: "forward.fill",
                            variant: .ghost
                        ) {
                            // Advance round logic
                        }
                    }
                }
                
                Spacer()
            }
            .padding(20)
        }
        .background(FWColors.background)
    }
    
    private func loadMessages() {
        // Load messages from appState or fetch from Supabase
        messages = appState.recentMessages.filter { $0.debateRoomId == debate.id }
    }
}
