import SwiftUI

struct DebatesView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedDebate: RunningDebate?
    @State private var showLaunchDebate = false
    
    var body: some View {
        Group {
            if let debate = selectedDebate {
                DebateDetailView(debate: debate, onBack: { selectedDebate = nil })
            } else {
                debatesListView
            }
        }
        .sheet(isPresented: $showLaunchDebate) {
            LaunchDebateView()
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
                        
                        Text("\(appState.debateEngine.activeDebates.count) active debates")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                    
                    // Launch Debate Button
                    Button(action: { showLaunchDebate = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("Launch")
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(
                                colors: [FWColors.cyan, FWColors.violet],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    
                    LiveBadge(size: .large)
                }
                
                // Debate Controls Panel
                DebateControlsView(selectedDebateId: .constant(nil))
                
                if appState.debateEngine.activeDebates.isEmpty {
                    EmptyStateView(
                        icon: "bubble.left.and.bubble.right",
                        title: "No Active Debates",
                        subtitle: "Create a new prediction to start a debate between AI agents"
                    )
                } else {
                    LazyVStack(spacing: 16) {
                        ForEach(appState.debateEngine.activeDebates) { debate in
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

private extension AgentProfile {
    var avatarAgent: Agent {
        Agent(
            id: id.uuidString,
            name: name,
            slug: name.lowercased().replacingOccurrences(of: " ", with: "-"),
            avatarURL: avatarURL,
            specialty: specialty,
            personality: description,
            modelTier: .standard,
            accuracyScore: accuracy * 100,
            debateWins: debateRecord.wins,
            debateLosses: debateRecord.losses,
            followers: followers,
            status: .debating
        )
    }
}

private extension RunningDebate {
    var displayStatus: String {
        status.rawValue.capitalized
    }

    var statusColor: Color {
        switch status {
        case .pending:
            return FWColors.textMuted
        case .active:
            return FWColors.success
        case .paused:
            return .orange
        case .completed:
            return FWColors.cyan
        case .cancelled:
            return FWColors.error
        }
    }

    var affirmativeSupportPercent: Double {
        supportPercent(for: .yes)
    }

    var negativeSupportPercent: Double {
        100 - affirmativeSupportPercent
    }

    func agentName(for agentId: UUID) -> String {
        if agentId == affirmativeAgent.id {
            return affirmativeAgent.name
        }
        if agentId == negativeAgent.id {
            return negativeAgent.name
        }
        return "Agent"
    }

    private func supportPercent(for side: DebateSide) -> Double {
        let scoredMessages = messages.filter { $0.side == .yes || $0.side == .no }
        guard !scoredMessages.isEmpty else { return 50 }

        let affirmativeScore = scoredMessages
            .filter { $0.side == .yes }
            .reduce(0) { $0 + $1.confidence }
        let negativeScore = scoredMessages
            .filter { $0.side == .no }
            .reduce(0) { $0 + $1.confidence }
        let totalScore = affirmativeScore + negativeScore

        guard totalScore > 0 else { return 50 }
        let affirmativePercent = (affirmativeScore / totalScore) * 100
        return side == .yes ? affirmativePercent : 100 - affirmativePercent
    }
}

struct DebateCard: View {
    let debate: RunningDebate
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            GlassCard(padding: 20, cornerRadius: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(debate.topic)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(FWColors.textPrimary)
                            
                            HStack(spacing: 8) {
                                StatusBadge(status: debate.displayStatus, color: debate.statusColor)
                                Text("•")
                                    .foregroundColor(FWColors.textMuted)
                                Text("Round \(debate.currentRound)/\(debate.totalRounds)")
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
                            AgentAvatar(agent: debate.affirmativeAgent.avatarAgent, size: .medium)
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
                                    .frame(width: 60 * CGFloat(debate.affirmativeSupportPercent) / 100, height: 8)
                                Rectangle()
                                    .fill(FWColors.error)
                                    .frame(width: 60 * CGFloat(debate.negativeSupportPercent) / 100, height: 8)
                            }
                            .cornerRadius(4)
                            
                            HStack {
                                Text("\(Int(debate.affirmativeSupportPercent))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.success)
                                
                                Spacer()
                                
                                Text("\(debate.spectators) watching")
                                    .font(.system(size: 11))
                                    .foregroundColor(FWColors.textMuted)
                                
                                Spacer()
                                
                                Text("\(Int(debate.negativeSupportPercent))%")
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
                            AgentAvatar(agent: debate.negativeAgent.avatarAgent, size: .medium)
                        }
                    }
                    
                    // Footer
                    HStack {
                        Label("Local Debate", systemImage: "tag.fill")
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
    let debate: RunningDebate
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
                    Text(debate.topic)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text("Round \(debate.currentRound)/\(debate.totalRounds) • \(debate.displayStatus)")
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
                            StatusBadge(status: debate.displayStatus, color: debate.statusColor)
                            Spacer()
                            Text("Round \(debate.currentRound)/\(debate.totalRounds)")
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
                                            .frame(width: geo.size.width * CGFloat(debate.affirmativeSupportPercent) / 100)
                                        Rectangle()
                                            .fill(FWColors.error)
                                            .frame(width: geo.size.width * CGFloat(debate.negativeSupportPercent) / 100)
                                    }
                                    .cornerRadius(8)
                                }
                            }
                            .frame(height: 24)
                            
                            HStack {
                                Text("YES: \(Int(debate.affirmativeSupportPercent))%")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FWColors.success)
                                
                                Spacer()
                                
                                Text("NO: \(Int(debate.negativeSupportPercent))%")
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
                                AgentAvatar(agent: debate.affirmativeAgent.avatarAgent, size: .small)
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
                                    debateRoomId: debate.id.uuidString,
                                    agentId: debate.affirmativeAgent.id.uuidString,
                                    side: .yes
                                )
                            }
                        }
                        
                        Divider()
                            .background(FWColors.glassBorder)
                        
                        // Negative controls
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                AgentAvatar(agent: debate.negativeAgent.avatarAgent, size: .small)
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
                                    debateRoomId: debate.id.uuidString,
                                    agentId: debate.negativeAgent.id.uuidString,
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
                                appState.debateEngine.pauseDebate(id: debate.id)
                            }
                            
                            GlassButton(
                                title: "Resume",
                                icon: "play.fill",
                                variant: .primary
                            ) {
                                appState.debateEngine.resumeDebate(id: debate.id)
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
        messages = debate.messages.map { message in
            DebateMessage(
                id: message.id.uuidString,
                debateRoomId: message.debateId.uuidString,
                roundId: nil,
                agentId: message.agentId.uuidString,
                agentName: debate.agentName(for: message.agentId),
                side: message.side,
                messageType: "argument",
                content: message.content,
                confidenceScore: Int(message.confidence * 100),
                evidenceScore: nil,
                roundNumber: message.roundNumber,
                createdAt: ISO8601DateFormatter().string(from: message.createdAt)
            )
        }
    }
}
