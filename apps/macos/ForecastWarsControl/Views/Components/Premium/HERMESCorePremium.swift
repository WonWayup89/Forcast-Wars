import SwiftUI

// MARK: - HERMES Core Premium

struct HERMESCorePremium: View {
    let size: CGFloat
    let pulse: Bool
    
    @State private var rotation1: Double = 0
    @State private var rotation2: Double = 0
    @State private var rotation3: Double = 0
    @State private var pulseScale: CGFloat = 1.0
    @State private var coreGlow: CGFloat = 25
    
    private var ring1Size: CGFloat { size * 1.8 }
    private var ring2Size: CGFloat { size * 1.4 }
    private var ring3Size: CGFloat { size * 1.0 }
    private var coreSize: CGFloat { size * 0.5 }
    
    var body: some View {
        ZStack {
            // Outer rotating ring (slowest) - cyan glow
            RotatingRing(
                size: ring1Size,
                color: Color.cyan.opacity(0.4),
                lineWidth: 1.5,
                rotation: rotation1,
                segments: 16,
                gapAngle: 12
            )
            
            // Middle rotating ring (medium speed, opposite direction) - purple
            RotatingRing(
                size: ring2Size,
                color: Color.purple.opacity(0.6),
                lineWidth: 2.5,
                rotation: rotation2,
                segments: 12,
                gapAngle: 15
            )
            
            // Inner rotating ring (fastest) - bright cyan
            RotatingRing(
                size: ring3Size,
                color: Color.cyan.opacity(0.8),
                lineWidth: 2,
                rotation: rotation3,
                segments: 8,
                gapAngle: 20
            )
            
            // Strong radial glow from center - extended for hero effect
            RadialGradient(
                colors: [
                    Color.cyan.opacity(0.5),
                    Color.blue.opacity(0.3),
                    Color.purple.opacity(0.15),
                    Color.clear
                ],
                center: .center,
                startRadius: 0,
                endRadius: size * 1.5
            )
            .frame(width: size * 3, height: size * 3)
            .scaleEffect(pulseScale)
            
            // Central hero orb
            ZStack {
                // Extended outer glow for hero effect
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.cyan.opacity(0.8),
                                Color.cyan.opacity(0.4),
                                Color.blue.opacity(0.2),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: coreSize * 2
                        )
                    )
                    .frame(width: coreSize * 4, height: coreSize * 4)
                    .shadow(color: Color.cyan.opacity(0.9), radius: coreGlow)
                    .shadow(color: Color.blue.opacity(0.6), radius: coreGlow * 1.5)
                    .shadow(color: Color.cyan.opacity(0.3), radius: coreGlow * 2.5)
                
                // Core circle with bright gradient
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white,
                                Color.cyan.opacity(0.9),
                                Color.blue.opacity(0.7)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: coreSize * 0.6
                        )
                    )
                    .frame(width: coreSize, height: coreSize)
                    // Strong multi-layer shadow for hero glow
                    .shadow(color: Color.white.opacity(0.9), radius: 15, x: 0, y: 0)
                    .shadow(color: Color.cyan.opacity(0.8), radius: 30, x: 0, y: 0)
                    .shadow(color: Color.blue.opacity(0.5), radius: 50, x: 0, y: 0)
                
                // Face/Profile icon inside core
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: coreSize * 0.5, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.cyan.opacity(0.9))
                    .shadow(color: Color.white.opacity(0.8), radius: 4)
                
                // Inner highlight for depth
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.9),
                                Color.white.opacity(0.3),
                                Color.clear
                            ],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: coreSize * 0.4
                        )
                    )
                    .frame(width: coreSize * 0.7, height: coreSize * 0.7)
            }
            .scaleEffect(pulseScale)
            
            // Hero labels - positioned like reference
            VStack(spacing: 3) {
                Text("HERMES")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: Color.cyan.opacity(0.8), radius: 10, x: 0, y: 0)
                    .shadow(color: Color.blue.opacity(0.5), radius: 20, x: 0, y: 0)
                
                Text("Orchestrator Core")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
                
                Text("100%")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.cyan)
                    .shadow(color: Color.cyan.opacity(0.6), radius: 6)
            }
            .offset(y: size * 1.1)
        }
        .frame(width: size * 2.5, height: size * 3)
        .onAppear {
            startAnimations()
        }
    }
    
    private func startAnimations() {
        // Ring 1: Slow clockwise
        withAnimation(
            .linear(duration: 30)
            .repeatForever(autoreverses: false)
        ) {
            rotation1 = 360
        }
        
        // Ring 2: Medium counter-clockwise
        withAnimation(
            .linear(duration: 20)
            .repeatForever(autoreverses: false)
        ) {
            rotation2 = -360
        }
        
        // Ring 3: Fast clockwise
        withAnimation(
            .linear(duration: 10)
            .repeatForever(autoreverses: false)
        ) {
            rotation3 = 360
        }
        
        // Pulse animation
        if pulse {
            withAnimation(
                .easeInOut(duration: 2)
                .repeatForever(autoreverses: true)
            ) {
                pulseScale = 1.1
                coreGlow = 35
            }
        }
    }
}

// MARK: - Rotating Ring

struct RotatingRing: View {
    let size: CGFloat
    let color: Color
    let lineWidth: CGFloat
    let rotation: Double
    let segments: Int
    let gapAngle: Double
    
    var body: some View {
        Canvas(opaque: false, colorMode: .linear) { context, _ in
            // Enable high quality rendering
            context.addFilter(.luminanceToAlpha)
            
            let center = CGPoint(x: size / 2, y: size / 2)
            let radius = (size - lineWidth) / 2
            
            for i in 0..<segments {
                let startAngle = Double(i) * (360.0 / Double(segments)) + rotation
                let endAngle = startAngle + (360.0 / Double(segments)) - gapAngle
                
                // Use high precision arc rendering with antialiasing
                let path = Path { path in
                    path.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(startAngle),
                        endAngle: .degrees(endAngle),
                        clockwise: false
                    )
                }
                
                // Use smooth stroke with precise line width
                context.stroke(
                    path,
                    with: .color(color),
                    lineWidth: max(lineWidth, 1.0)
                )
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Constellation Node Premium

struct ConstellationNodePremium: View {
    let name: String
    let subtitle: String
    let icon: String
    let color: Color
    let position: CGPoint
    let isActive: Bool
    let onTap: () -> Void
    
    @State private var isHovered: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 0.6
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                // Node circle
                ZStack {
                    // Outer glow ring with high quality stroke
                    Circle()
                        .stroke(color.opacity(glowOpacity), lineWidth: 2)
                        .frame(width: 56, height: 56)
                        // Multi-layer shadow for smoother glow
                        .shadow(color: color.opacity(0.8), radius: isHovered ? 16 : 8, x: 0, y: 0)
                        .shadow(color: color.opacity(0.4), radius: isHovered ? 24 : 12, x: 0, y: 0)
                    
                    // Glow fill with smoother gradient
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    color.opacity(0.5),
                                    color.opacity(0.2),
                                    color.opacity(0.05),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 28
                            )
                        )
                        .frame(width: 50, height: 50)
                    
                    // Background
                    Circle()
                        .fill(Color.black.opacity(0.6))
                        .frame(width: 44, height: 44)
                    
                    // Icon - use hierarchical rendering for best quality
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(color)
                }
                .scaleEffect(pulseScale)
                
                // Labels - match reference: NAME / CONSTELLATION / subtitle
                VStack(spacing: 1) {
                    Text(name)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: color.opacity(0.5), radius: 3)
                    
                    Text("CONSTELLATION")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(color.opacity(0.9))
                        .shadow(color: color.opacity(0.4), radius: 3)
                    
                    Text(subtitle)
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
        }
        .buttonStyle(.plain)
        .position(position)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .onAppear {
            if isActive {
                withAnimation(
                    .easeInOut(duration: 2)
                    .repeatForever(autoreverses: true)
                ) {
                    pulseScale = 1.15
                    glowOpacity = 1.0
                }
            }
        }
    }
}

// MARK: - Animated Connection Line

struct AnimatedConnectionLine: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color
    let animated: Bool
    
    @State private var progress: CGFloat = 0
    @State private var particleOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Base line (subtle glow underneath)
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .stroke(
                color.opacity(0.15),
                style: StrokeStyle(
                    lineWidth: 3,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .shadow(color: color.opacity(0.4), radius: 6, x: 0, y: 0)
            
            // Dashed guide line
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .stroke(
                color.opacity(0.25),
                style: StrokeStyle(
                    lineWidth: 1,
                    lineCap: .round,
                    lineJoin: .round,
                    dash: [3, 6],
                    dashPhase: 0
                )
            )
            
            // Animated glowing beam
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .trim(from: 0, to: progress)
            .stroke(
                color.opacity(0.8),
                style: StrokeStyle(
                    lineWidth: 2,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .shadow(color: color.opacity(0.8), radius: 8, x: 0, y: 0)
            .shadow(color: color.opacity(0.4), radius: 16, x: 0, y: 0)
            
            // Traveling particle
            if animated {
                ParticleView(color: color)
                    .position(
                        x: from.x + (to.x - from.x) * particleOffset,
                        y: from.y + (to.y - from.y) * particleOffset
                    )
            }
        }
        .onAppear {
            if animated {
                // Draw animation
                withAnimation(.easeOut(duration: 1.5)) {
                    progress = 1
                }
                
                // Particle animation
                withAnimation(
                    .linear(duration: 3)
                    .repeatForever(autoreverses: false)
                ) {
                    particleOffset = 1
                }
            } else {
                progress = 1
            }
        }
    }
}

// MARK: - Particle View

struct ParticleView: View {
    let color: Color
    
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .shadow(color: color, radius: 8)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 0.5)
                    .repeatForever(autoreverses: true)
                ) {
                    scale = 1.5
                }
            }
    }
}

// MARK: - Constellation Data

struct ConstellationData {
    let id = UUID()
    let name: String
    let subtitle: String
    let icon: String
    let color: Color
    let angle: Double
    let distance: CGFloat
    let agentCount: Int
}

// MARK: - Preview

#Preview("HERMES Core & Constellation") {
    ZStack {
        Color.black.ignoresSafeArea()
        
        // Background starfield simulation
        RadialGradient(
            colors: [Color(hex: "#0a0f1c"), Color(hex: "#020817")],
            center: .center,
            startRadius: 0,
            endRadius: 400
        )
        .ignoresSafeArea()
        
        // Constellation layout
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            
            ZStack {
                // HERMES Core
                HERMESCorePremium(size: 100, pulse: true)
                    .position(center)
                
                // Connection lines to nodes
                let constellations = [
                    ConstellationData(name: "RESEARCH", subtitle: "24 Agents", icon: "magnifyingglass", color: .purple, angle: 210, distance: 180, agentCount: 24),
                    ConstellationData(name: "INTELLIGENCE", subtitle: "18 Agents", icon: "brain.head.profile", color: .green, angle: 330, distance: 160, agentCount: 18),
                    ConstellationData(name: "DEBATE", subtitle: "14 Active", icon: "bubble.left.and.bubble.right", color: .orange, angle: 30, distance: 140, agentCount: 14),
                    ConstellationData(name: "CONTENT", subtitle: "22 Agents", icon: "doc.text", color: .blue, angle: 90, distance: 200, agentCount: 22),
                    ConstellationData(name: "STRATEGY", subtitle: "16 Agents", icon: "chess", color: .yellow, angle: 150, distance: 170, agentCount: 16),
                    ConstellationData(name: "OPERATIONS", subtitle: "19 Agents", icon: "gearshape.2", color: .pink, angle: 270, distance: 150, agentCount: 19)
                ]
                
                // Draw connections first (behind nodes)
                ForEach(constellations, id: \.id) { constellation in
                    let angleRad = constellation.angle * .pi / 180
                    let nodeX = center.x + cos(angleRad) * constellation.distance
                    let nodeY = center.y + sin(angleRad) * constellation.distance
                    
                    AnimatedConnectionLine(
                        from: center,
                        to: CGPoint(x: nodeX, y: nodeY),
                        color: constellation.color,
                        animated: true
                    )
                }
                
                // Draw nodes
                ForEach(constellations, id: \.id) { constellation in
                    let angleRad = constellation.angle * .pi / 180
                    let nodeX = center.x + cos(angleRad) * constellation.distance
                    let nodeY = center.y + sin(angleRad) * constellation.distance
                    
                    ConstellationNodePremium(
                        name: constellation.name,
                        subtitle: constellation.subtitle,
                        icon: constellation.icon,
                        color: constellation.color,
                        position: CGPoint(x: nodeX, y: nodeY),
                        isActive: constellation.name == "DEBATE"
                    ) {
                        print("Tapped \(constellation.name)")
                    }
                }
            }
        }
    }
    .frame(width: 800, height: 600)
}
