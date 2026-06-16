import SwiftUI

struct GlassCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 20
    var cornerRadius: CGFloat = 16
    var borderOpacity: Double = 0.08
    var hoverEffect: Bool = true
    
    @State private var isHovered = false
    
    init(
        padding: CGFloat = 20,
        cornerRadius: CGFloat = 16,
        borderOpacity: Double = 0.08,
        hoverEffect: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.borderOpacity = borderOpacity
        self.hoverEffect = hoverEffect
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(FWColors.glassBackground)
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        isHovered && hoverEffect ? FWColors.glassBorderHover : Color.white.opacity(borderOpacity),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
            .onHover { hovering in
                if hoverEffect {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isHovered = hovering
                    }
                }
            }
    }
}

struct GlassButton: View {
    let title: String
    let icon: String?
    var variant: ButtonVariant = .primary
    var action: () -> Void
    
    enum ButtonVariant {
        case primary, secondary, danger, ghost
    }
    
    @State private var isPressed = false
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(borderColor, lineWidth: 1)
            )
            .cornerRadius(10)
            .scaleEffect(isPressed ? 0.98 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
    
    private var backgroundColor: Color {
        switch variant {
        case .primary:
            return isHovered ? FWColors.cyan.opacity(0.2) : FWColors.cyan.opacity(0.15)
        case .secondary:
            return isHovered ? FWColors.glassBackground.opacity(1.5) : FWColors.glassBackground
        case .danger:
            return isHovered ? FWColors.error.opacity(0.2) : FWColors.error.opacity(0.15)
        case .ghost:
            return Color.clear
        }
    }
    
    private var foregroundColor: Color {
        switch variant {
        case .primary:
            return FWColors.cyan
        case .secondary:
            return FWColors.textSecondary
        case .danger:
            return FWColors.error
        case .ghost:
            return FWColors.textMuted
        }
    }
    
    private var borderColor: Color {
        switch variant {
        case .primary:
            return FWColors.cyan.opacity(isHovered ? 0.4 : 0.25)
        case .secondary:
            return FWColors.glassBorderHover
        case .danger:
            return FWColors.error.opacity(isHovered ? 0.4 : 0.25)
        case .ghost:
            return Color.clear
        }
    }
}
