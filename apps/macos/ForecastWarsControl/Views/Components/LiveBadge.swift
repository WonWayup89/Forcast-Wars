import SwiftUI

struct LiveBadge: View {
    var size: BadgeSize = .medium
    var pulse: Bool = true
    
    enum BadgeSize {
        case small, medium, large
        
        var fontSize: CGFloat {
            switch self {
            case .small: return 10
            case .medium: return 12
            case .large: return 14
            }
        }
        
        var padding: EdgeInsets {
            switch self {
            case .small: return EdgeInsets(top: 3, leading: 8, bottom: 3, trailing: 8)
            case .medium: return EdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10)
            case .large: return EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
            }
        }
        
        var dotSize: CGFloat {
            switch self {
            case .small: return 5
            case .medium: return 6
            case .large: return 8
            }
        }
    }
    
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 1.0
    
    var body: some View {
        HStack(spacing: 6) {
            // Pulsing dot
            ZStack {
                Circle()
                    .fill(FWColors.error)
                    .frame(width: size.dotSize, height: size.dotSize)
                
                if pulse {
                    Circle()
                        .fill(FWColors.error)
                        .frame(width: size.dotSize * pulseScale, height: size.dotSize * pulseScale)
                        .opacity(pulseOpacity)
                }
            }
            
            Text("LIVE")
                .font(.system(size: size.fontSize, weight: .bold))
                .tracking(0.5)
                .foregroundColor(FWColors.error.opacity(0.9))
        }
        .padding(size.padding)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(FWColors.error.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(FWColors.error.opacity(0.25), lineWidth: 1)
        )
        .onAppear {
            if pulse {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    pulseScale = 2.5
                    pulseOpacity = 0
                }
            }
        }
    }
}

struct StatusBadge: View {
    let status: String
    var color: Color = FWColors.cyan
    
    var body: some View {
        Text(status.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(0.5)
            .foregroundColor(color.opacity(0.9))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(color.opacity(0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color.opacity(0.25), lineWidth: 1)
            )
    }
}

struct ConfidenceBadge: View {
    let score: Int
    
    var color: Color {
        if score >= 80 { return FWColors.success }
        if score >= 60 { return FWColors.warning }
        return FWColors.error
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 10))
            Text("\(score)%")
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(color.opacity(0.25), lineWidth: 1)
        )
    }
}
