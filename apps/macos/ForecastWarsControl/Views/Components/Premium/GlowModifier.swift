import SwiftUI

// MARK: - Glow Modifier

struct GlowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    let opacity: Double
    let animated: Bool
    let pulseDuration: Double
    
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 1.0
    
    func body(content: Content) -> some View {
        content
            // Multi-layer shadow for smoother, more realistic glow
            .shadow(color: color.opacity(opacity * 0.8 * pulseOpacity), radius: radius * 0.5 * pulseScale, x: 0, y: 0)
            .shadow(color: color.opacity(opacity * pulseOpacity), radius: radius * pulseScale, x: 0, y: 0)
            .shadow(color: color.opacity(opacity * 0.5 * pulseOpacity), radius: radius * 1.5 * pulseScale, x: 0, y: 0)
            .shadow(color: color.opacity(opacity * 0.25 * pulseOpacity), radius: radius * 2.5 * pulseScale, x: 0, y: 0)
            .onAppear {
                if animated {
                    withAnimation(
                        .easeInOut(duration: pulseDuration)
                        .repeatForever(autoreverses: true)
                    ) {
                        pulseScale = 1.2
                        pulseOpacity = 0.7
                    }
                }
            }
    }
}

// MARK: - Inner Glow Modifier

struct InnerGlowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .stroke(color.opacity(0.3), lineWidth: 2)
                    .blur(radius: 4)
                    .mask(
                        RoundedRectangle(cornerRadius: radius)
                            .fill(LinearGradient(
                                colors: [color, .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            ))
                    )
            )
    }
}

// MARK: - Neon Border Modifier

struct NeonBorderModifier: ViewModifier {
    let color: Color
    let lineWidth: CGFloat
    let animated: Bool
    
    @State private var glowIntensity: Double = 1.0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(color.opacity(glowIntensity), lineWidth: lineWidth)
                    .shadow(color: color.opacity(glowIntensity * 0.8), radius: 8, x: 0, y: 0)
                    .shadow(color: color.opacity(glowIntensity * 0.4), radius: 16, x: 0, y: 0)
            )
            .onAppear {
                if animated {
                    withAnimation(
                        .easeInOut(duration: 2)
                        .repeatForever(autoreverses: true)
                    ) {
                        glowIntensity = 0.6
                    }
                }
            }
    }
}

// MARK: - Holographic Text Modifier

struct HolographicTextModifier: ViewModifier {
    let shimmer: Bool
    
    @State private var shimmerOffset: CGFloat = -1
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    if shimmer {
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.4),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 2)
                        .offset(x: geo.size.width * shimmerOffset)
                        .mask(content)
                    }
                }
            )
            .onAppear {
                if shimmer {
                    withAnimation(
                        .linear(duration: 3)
                        .repeatForever(autoreverses: false)
                    ) {
                        shimmerOffset = 1
                    }
                }
            }
    }
}

// MARK: - View Extensions

extension View {
    func glow(
        color: Color = .cyan,
        radius: CGFloat = 10,
        opacity: Double = 0.6,
        animated: Bool = true,
        pulseDuration: Double = 2
    ) -> some View {
        modifier(GlowModifier(
            color: color,
            radius: radius,
            opacity: opacity,
            animated: animated,
            pulseDuration: pulseDuration
        ))
    }
    
    func innerGlow(color: Color = .white, radius: CGFloat = 16) -> some View {
        modifier(InnerGlowModifier(color: color, radius: radius))
    }
    
    func neonBorder(color: Color, lineWidth: CGFloat = 1, animated: Bool = true) -> some View {
        modifier(NeonBorderModifier(color: color, lineWidth: lineWidth, animated: animated))
    }
    
    func holographic(shimmer: Bool = true) -> some View {
        modifier(HolographicTextModifier(shimmer: shimmer))
    }
}

// MARK: - Radial Glow View

struct RadialGlow: View {
    let color: Color
    let radius: CGFloat
    let intensity: Double
    
    var body: some View {
        RadialGradient(
            colors: [
                color.opacity(intensity),
                color.opacity(intensity * 0.5),
                color.opacity(0)
            ],
            center: .center,
            startRadius: 0,
            endRadius: radius
        )
        .allowsHitTesting(false)
    }
}

// MARK: - Animated Glow Ring

struct AnimatedGlowRing: View {
    let color: Color
    let lineWidth: CGFloat
    let radius: CGFloat
    let rotationDuration: Double
    let pulseDuration: Double
    
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        Circle()
            .stroke(color.opacity(0.6), lineWidth: lineWidth)
            .frame(width: radius * 2, height: radius * 2)
            .rotationEffect(.degrees(rotation))
            .scaleEffect(scale)
            .shadow(color: color, radius: 10)
            .onAppear {
                // Rotation animation
                withAnimation(
                    .linear(duration: rotationDuration)
                    .repeatForever(autoreverses: false)
                ) {
                    rotation = 360
                }
                
                // Pulse animation
                withAnimation(
                    .easeInOut(duration: pulseDuration)
                    .repeatForever(autoreverses: true)
                ) {
                    scale = 1.1
                }
            }
    }
}

// MARK: - Preview

#Preview("Glow Effects") {
    VStack(spacing: 40) {
        // Glow modifier
        Text("GLOW TEXT")
            .font(.title)
            .foregroundColor(.cyan)
            .glow(color: .cyan, radius: 15)
        
        // Neon border
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.black.opacity(0.3))
            .frame(width: 200, height: 80)
            .neonBorder(color: .purple, lineWidth: 2)
        
        // Radial glow
        ZStack {
            RadialGlow(color: .cyan, radius: 100, intensity: 0.8)
            
            Circle()
                .fill(.white)
                .frame(width: 40, height: 40)
        }
        .frame(width: 200, height: 200)
        
        // Animated ring
        AnimatedGlowRing(
            color: .cyan,
            lineWidth: 2,
            radius: 60,
            rotationDuration: 10,
            pulseDuration: 2
        )
    }
    .padding()
    .background(Color.black)
}
