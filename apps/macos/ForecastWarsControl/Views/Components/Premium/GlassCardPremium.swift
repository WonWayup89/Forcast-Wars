import SwiftUI

// MARK: - Glass Card Style

enum GlassCardStyle {
    case `default`
    case elevated
    case highlighted
    case dark
    
    var backgroundOpacity: Double {
        switch self {
        case .default: return 0.03
        case .elevated: return 0.05
        case .highlighted: return 0.08
        case .dark: return 0.12
        }
    }
    
    var borderOpacity: Double {
        switch self {
        case .default: return 0.08
        case .elevated: return 0.12
        case .highlighted: return 0.2
        case .dark: return 0.15
        }
    }
    
    var shadowRadius: CGFloat {
        switch self {
        case .default: return 10
        case .elevated: return 20
        case .highlighted: return 30
        case .dark: return 15
        }
    }
}

// MARK: - Glass Card Premium

struct GlassCardPremium<Content: View>: View {
    let content: Content
    let style: GlassCardStyle
    let cornerRadius: CGFloat
    let padding: CGFloat
    let accentColor: Color?
    let animated: Bool
    let glowOnHover: Bool
    
    @State private var isHovered: Bool = false
    @State private var glowOpacity: Double = 0
    
    init(
        style: GlassCardStyle = .default,
        cornerRadius: CGFloat = 16,
        padding: CGFloat = 20,
        accentColor: Color? = nil,
        animated: Bool = true,
        glowOnHover: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.style = style
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.accentColor = accentColor
        self.animated = animated
        self.glowOnHover = glowOnHover
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    // Base glass layer
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(Color.white.opacity(style.backgroundOpacity))
                    
                    // Top highlight (glass reflection)
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.1),
                                    Color.white.opacity(0.02),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                    
                    // Accent gradient overlay (if provided)
                    if let accent = accentColor {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(
                                RadialGradient(
                                    colors: [
                                        accent.opacity(0.1),
                                        accent.opacity(0.02),
                                        Color.clear
                                    ],
                                    center: .topLeading,
                                    startRadius: 0,
                                    endRadius: 200
                                )
                            )
                    }
                    
                    // Hover glow effect
                    if glowOnHover {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(
                                (accentColor ?? .cyan).opacity(glowOpacity),
                                lineWidth: 1.5
                            )
                            .shadow(
                                color: (accentColor ?? .cyan).opacity(glowOpacity * 0.5),
                                radius: 20
                            )
                    }
                }
            )
            .overlay(
                // Border
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        Color.white.opacity(isHovered && glowOnHover ? 0.2 : style.borderOpacity),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color.black.opacity(0.3),
                radius: isHovered ? style.shadowRadius * 1.5 : style.shadowRadius,
                x: 0,
                y: isHovered ? 12 : 8
            )
            .onHover { hovering in
                if glowOnHover {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isHovered = hovering
                        glowOpacity = hovering ? 0.5 : 0
                    }
                }
            }
    }
}

// MARK: - Glass Card Modifiers

extension View {
    func glassCard(
        style: GlassCardStyle = .default,
        cornerRadius: CGFloat = 16,
        padding: CGFloat = 20,
        accentColor: Color? = nil
    ) -> some View {
        GlassCardPremium(
            style: style,
            cornerRadius: cornerRadius,
            padding: padding,
            accentColor: accentColor
        ) {
            self
        }
    }
}

// MARK: - Status Card Premium

struct StatusCardPremium: View {
    let title: String
    let value: String
    let color: Color
    let icon: String?
    let onTap: (() -> Void)?
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: { onTap?() }) {
            HStack(spacing: 12) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(color)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Text(value)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minWidth: 140)
            .background(
                ZStack {
                    // Glass background
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.03))
                    
                    // Color glow - multi-layer for smoother appearance
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(color.opacity(isHovered ? 0.6 : 0.3), lineWidth: 1)
                        .shadow(color: color.opacity(isHovered ? 0.5 : 0.25), radius: isHovered ? 10 : 5, x: 0, y: 0)
                        .shadow(color: color.opacity(isHovered ? 0.3 : 0.15), radius: isHovered ? 16 : 8, x: 0, y: 0)
                }
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Sidebar Item Premium

struct SidebarItemPremium: View {
    let icon: String
    let title: String
    let subtitle: String
    let isActive: Bool
    let accentColor: Color
    let badgeCount: Int?
    let onTap: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Icon container
                ZStack {
                    Circle()
                        .fill(isActive ? accentColor.opacity(0.2) : Color.white.opacity(0.05))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundColor(isActive ? accentColor : .white.opacity(0.7))
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: isActive ? .semibold : .medium))
                        .foregroundColor(isActive ? .white : .white.opacity(0.85))
                    
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }
                
                Spacer()
                
                // Badge
                if let count = badgeCount, count > 0 {
                    Text("\(count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor)
                        .clipShape(Capsule())
                }
                
                // Active indicator
                if isActive {
                    Circle()
                        .fill(accentColor)
                        .frame(width: 6, height: 6)
                        .shadow(color: accentColor, radius: 4)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    isActive
                        ? accentColor.opacity(0.15)
                        : (isHovered ? Color.white.opacity(0.03) : Color.clear)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(
                    isActive ? accentColor.opacity(0.4) : Color.clear,
                    lineWidth: 1
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Preview

#Preview("Glass Card Premium") {
    ZStack {
        Color.black.ignoresSafeArea()
        
        VStack(spacing: 24) {
            // Default glass card
            GlassCardPremium(accentColor: .cyan) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Default Glass")
                        .font(.headline)
                    Text("With cyan accent")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .frame(width: 280)
            
            // Elevated glass card
            GlassCardPremium(style: .elevated, accentColor: .purple) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Elevated Glass")
                        .font(.headline)
                    Text("With purple accent")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .frame(width: 280)
            
            // Status cards
            HStack(spacing: 16) {
                StatusCardPremium(
                    title: "System Health",
                    value: "98%",
                    color: .green,
                    icon: "heart.fill",
                    onTap: nil
                )
                
                StatusCardPremium(
                    title: "Active Agents",
                    value: "127",
                    color: .blue,
                    icon: "person.3.fill",
                    onTap: nil
                )
            }
            
            // Sidebar items
            VStack(spacing: 4) {
                SidebarItemPremium(
                    icon: "sparkles",
                    title: "Constellation",
                    subtitle: "Live Overview",
                    isActive: true,
                    accentColor: .cyan,
                    badgeCount: nil
                ) {}
                
                SidebarItemPremium(
                    icon: "bubble.left.and.bubble.right",
                    title: "Debates",
                    subtitle: "Active Wars",
                    isActive: false,
                    accentColor: .orange,
                    badgeCount: 3
                ) {}
            }
            .padding()
            .background(Color.white.opacity(0.03))
            .cornerRadius(16)
        }
        .padding(40)
    }
}
