import SwiftUI

// MARK: - Live Debate Feed Panel

struct LiveDebateFeedPanel: View {
    @EnvironmentObject var appState: AppState
    let onViewAllDebates: (() -> Void)?
    let onEnterDebate: ((UUID) -> Void)?
    
    var body: some View {
        GlassCardPremium(
            style: .default,
            cornerRadius: 16,
            padding: 0,
            accentColor: .cyan
        ) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("LIVE DEBATE FEED")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                        .tracking(1)
                    
                    Spacer()
                    
                    Button(action: { onViewAllDebates?() }) {
                        Text("View All Debates →")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.cyan)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.02))
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // Active debate
                if let debate = appState.debateEngine.activeDebates.first {
                    ActiveDebateCard(debate: debate, onEnterDebate: onEnterDebate)
                        .padding(16)
                } else {
                    EmptyDebateStatePremium()
                        .padding(40)
                }
            }
        }
    }
}

// MARK: - Active Debate Card

struct ActiveDebateCard: View {
    let debate: RunningDebate
    let onEnterDebate: ((UUID) -> Void)?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title and round badge
            HStack {
                Text("Will AGI arrive before 2032?")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                
                Spacer()
                
                RoundBadge(round: debate.currentRound, phase: "Rebuttal")
            }
            
            // Agent matchup
            HStack(spacing: 12) {
                // Affirmative agent
                AgentPreview(
                    name: debate.affirmativeAgent.name,
                    side: "Affirmative",
                    confidence: 78,
                    color: .cyan,
                    avatar: debate.affirmativeAgent.name
                )
                
                Text("VS")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                
                // Negative agent
                AgentPreview(
                    name: debate.negativeAgent.name,
                    side: "Negative",
                    confidence: 62,
                    color: .orange,
                    avatar: debate.negativeAgent.name
                )
            }
            
            Divider()
                .background(Color.white.opacity(0.08))
            
            // Recent arguments
            VStack(alignment: .leading, spacing: 10) {
                ArgumentRow(
                    agent: debate.affirmativeAgent.name,
                    action: "presented new evidence",
                    color: .cyan,
                    time: "2m ago"
                )
                
                ArgumentRow(
                    agent: debate.negativeAgent.name,
                    action: "challenged assumption",
                    color: .orange,
                    time: "2m ago"
                )
                
                ArgumentRow(
                    agent: "FactAgent",
                    action: "verified 3 claims",
                    color: .green,
                    time: "1m ago"
                )
            }
            
            // Enter button
            Button(action: { onEnterDebate?(debate.id) }) {
                HStack {
                    Text("Enter Debate Arena")
                        .font(.system(size: 12, weight: .medium))
                    
                    Spacer()
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.cyan.opacity(0.2))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.cyan.opacity(0.4), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Agent Preview

struct AgentPreview: View {
    let name: String
    let side: String
    let confidence: Int
    let color: Color
    let avatar: String
    
    var body: some View {
        HStack(spacing: 10) {
            // Avatar
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 40, height: 40)
                    .shadow(color: color, radius: 8)
                
                Image(systemName: "person.fill")
                    .font(.system(size: 16, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(side)
                    .font(.system(size: 9))
                    .foregroundColor(color.opacity(0.8))
                
                // Confidence bar
                HStack(spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white.opacity(0.1))
                                .frame(height: 4)
                            
                            RoundedRectangle(cornerRadius: 2)
                                .fill(color)
                                .frame(width: geo.size.width * CGFloat(confidence) / 100, height: 4)
                        }
                    }
                    .frame(width: 40, height: 4)
                    
                    Text("\(confidence)%")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Round Badge

struct RoundBadge: View {
    let round: Int
    let phase: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text("Round \(round)")
                .font(.system(size: 10, weight: .bold))
            
            Text(phase)
                .font(.system(size: 8, weight: .medium))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(
                    LinearGradient(
                        colors: [Color.orange.opacity(0.6), Color.red.opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.orange.opacity(0.5), lineWidth: 1)
        )
    }
}

// MARK: - Argument Row

struct ArgumentRow: View {
    let agent: String
    let action: String
    let color: Color
    let time: String
    
    var body: some View {
        HStack(spacing: 8) {
            // Agent indicator
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            
            // Icon
            Image(systemName: iconForAction(action))
                .font(.system(size: 10, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(color)
                .frame(width: 16)
            
            // Text
            HStack(spacing: 4) {
                Text(agent)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(color)
                
                Text(action)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
            }
            
            Spacer()
            
            // Time
            Text(time)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.4))
        }
    }
    
    private func iconForAction(_ action: String) -> String {
        if action.contains("evidence") { return "doc.text" }
        if action.contains("challenged") { return "exclamationmark.triangle" }
        if action.contains("verified") { return "checkmark.shield" }
        if action.contains("updated") { return "arrow.up.circle" }
        if action.contains("rebutted") { return "arrow.uturn.left" }
        return "bubble.left"
    }
}

// MARK: - Empty State

struct EmptyDebateStatePremium: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.white.opacity(0.2))
            
            Text("No Active Debates")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
            
            Text("Launch a debate from the sidebar to begin")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Agent Communications Panel

struct AgentCommunicationsPanel: View {
    @EnvironmentObject var appState: AppState
    @State private var messages: [AgentCommMessage] = []
    let onClose: (() -> Void)?
    
    var body: some View {
        GlassCardPremium(
            style: .default,
            cornerRadius: 16,
            padding: 0,
            accentColor: .purple
        ) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("AGENT COMMUNICATIONS")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                        .tracking(1)
                    
                    Spacer()
                    
                    Button(action: { onClose?() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.02))
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // Messages list
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in
                            CommunicationRow(message: message)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                            
                            if index < messages.count - 1 {
                                Divider()
                                    .background(Color.white.opacity(0.05))
                                    .padding(.leading, 16)
                            }
                        }
                    }
                }
            }
        }
        .onAppear {
            messages = sampleMessages()
        }
    }
    
    private func sampleMessages() -> [AgentCommMessage] {
        [
            AgentCommMessage(from: "Athena", to: "FactAgent", text: "Verifying statistical claim...", secondsAgo: 2, color: .cyan),
            AgentCommMessage(from: "FactAgent", to: "Athena", text: "Claim verified. Source: arXiv:2401.12234", secondsAgo: 2, color: .green),
            AgentCommMessage(from: "Prometheus", to: "Athena", text: "Correlation ≠ Causation", secondsAgo: 3, color: .orange),
            AgentCommMessage(from: "Prometheus", to: "Prometheus", text: "Addressing causation in point 4...", secondsAgo: 4, color: .orange),
            AgentCommMessage(from: "JudgeAgent", to: "Both", text: "Evaluating rebuttals...", secondsAgo: 5, color: .purple)
        ]
    }
}

// MARK: - Communication Row

struct CommunicationRow: View {
    let message: AgentCommMessage
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Direction indicator
            VStack(spacing: 2) {
                Circle()
                    .fill(message.color)
                    .frame(width: 8, height: 8)
                
                Image(systemName: "arrow.down")
                    .font(.system(size: 8, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.white.opacity(0.3))
                
                Circle()
                    .fill(.white.opacity(0.5))
                    .frame(width: 6, height: 6)
            }
            .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 4) {
                // Names
                HStack(spacing: 4) {
                    Text(message.from)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(message.color)
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 8, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.white.opacity(0.4))
                    
                    Text(message.to)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                }
                
                // Message
                Text(message.text)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(2)
            }
            
            Spacer()
            
            // Time
            Text("\(message.secondsAgo)s")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.4))
        }
    }
}

// MARK: - Preview

#Preview("Panels") {
    ZStack {
        Color.black.ignoresSafeArea()
        
        HStack(spacing: 20) {
            LiveDebateFeedPanel(onViewAllDebates: nil, onEnterDebate: nil)
                .frame(width: 340, height: 420)
            
            AgentCommunicationsPanel(onClose: nil)
                .frame(width: 340, height: 420)
        }
        .padding(40)
    }
    .environmentObject(AppState())
}
