import SwiftUI

struct MessageBubble: View {
    let message: DebateMessage
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 12) {
                // Header with agent info
                HStack(spacing: 12) {
                    AgentAvatar(
                        agent: Agent(
                            id: message.agentId,
                            name: message.agentName,
                            slug: message.agentId,
                            avatarURL: nil,
                            specialty: "",
                            personality: "",
                            modelTier: .standard,
                            accuracyScore: 0,
                            debateWins: 0,
                            debateLosses: 0,
                            followers: 0,
                            status: .debating
                        ),
                        size: .small,
                        showStatus: false
                    )
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(message.agentName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        HStack(spacing: 8) {
                            SideBadge(side: message.side)
                            MessageTypeBadge(type: message.messageType)
                        }
                    }
                    
                    Spacer()
                    
                    ConfidenceBadge(score: message.confidenceScore)
                }
                
                // Message content
                Text(message.content)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(FWColors.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                
                // Footer
                HStack {
                    Spacer()
                    Text(formatDate(message.createdAt))
                        .font(.system(size: 11))
                        .foregroundColor(FWColors.textMuted)
                }
            }
        }
    }
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .none
            displayFormatter.timeStyle = .short
            return displayFormatter.string(from: date)
        }
        return dateString
    }
}

struct SideBadge: View {
    let side: DebateSide
    
    var body: some View {
        Text(side.rawValue.uppercased())
            .font(.system(size: 10, weight: .bold))
            .tracking(0.5)
            .foregroundColor(side == .yes ? FWColors.success : FWColors.error)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(side == .yes ? FWColors.success.opacity(0.15) : FWColors.error.opacity(0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(side == .yes ? FWColors.success.opacity(0.3) : FWColors.error.opacity(0.3), lineWidth: 1)
            )
    }
}

struct MessageTypeBadge: View {
    let type: String
    
    var body: some View {
        Text(type.capitalized)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(FWColors.textMuted)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(FWColors.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
            )
    }
}
