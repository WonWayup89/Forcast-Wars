import SwiftUI

struct AgentAvatar: View {
    let agent: Agent
    var size: AvatarSize = .medium
    var showStatus: Bool = true
    
    enum AvatarSize {
        case small, medium, large, xlarge
        
        var dimension: CGFloat {
            switch self {
            case .small: return 32
            case .medium: return 48
            case .large: return 64
            case .xlarge: return 80
            }
        }
        
        var statusIndicatorSize: CGFloat {
            switch self {
            case .small: return 8
            case .medium: return 10
            case .large: return 12
            case .xlarge: return 14
            }
        }
        
        var fontSize: CGFloat {
            switch self {
            case .small: return 14
            case .medium: return 20
            case .large: return 28
            case .xlarge: return 36
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Avatar image or initials
            Group {
                if let avatarURL = agent.avatarURL,
                   let url = URL(string: avatarURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            initialsView
                        }
                    }
                } else {
                    initialsView
                }
            }
            .frame(width: size.dimension, height: size.dimension)
            .background(
                Circle()
                    .fill(gradientBackground)
            )
            .overlay(
                Circle()
                    .stroke(FWColors.glassBorderHover, lineWidth: 2)
            )
            .clipShape(Circle())
            
            // Status indicator
            if showStatus {
                Circle()
                    .fill(statusColor)
                    .frame(width: size.statusIndicatorSize, height: size.statusIndicatorSize)
                    .overlay(
                        Circle()
                            .stroke(FWColors.background, lineWidth: 2)
                    )
                    .offset(x: size.statusIndicatorSize * 0.3, y: size.statusIndicatorSize * 0.3)
            }
        }
    }
    
    private var initialsView: some View {
        Text(initials)
            .font(.system(size: size.fontSize, weight: .bold))
            .foregroundColor(.white)
    }
    
    private var initials: String {
        let components = agent.name.components(separatedBy: " ")
        if components.count > 1 {
            return String(components[0].prefix(1)) + String(components[1].prefix(1))
        }
        return String(agent.name.prefix(2)).uppercased()
    }
    
    private var gradientBackground: LinearGradient {
        switch agent.modelTier {
        case .premium:
            return FWColors.cyanGradient
        case .standard:
            return FWColors.violetGradient
        case .basic:
            return LinearGradient(
                colors: [Color.gray.opacity(0.6), Color.gray.opacity(0.4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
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

struct AgentCard: View {
    let agent: Agent
    
    var body: some View {
        GlassCard {
            HStack(spacing: 16) {
                AgentAvatar(agent: agent, size: .large)
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(agent.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Text(agent.specialty)
                        .font(.system(size: 13))
                        .foregroundColor(FWColors.textMuted)
                    
                    HStack(spacing: 12) {
                        Label("\(Int(agent.accuracyScore))%", systemImage: "target")
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.cyan)
                        
                        Label("\(agent.debateWins)W", systemImage: "trophy.fill")
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.success)
                        
                        Label("\(agent.followers)", systemImage: "person.2.fill")
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.violet)
                    }
                }
                
                Spacer()
                
                StatusBadge(status: agent.status.rawValue, color: statusColor)
            }
        }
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
