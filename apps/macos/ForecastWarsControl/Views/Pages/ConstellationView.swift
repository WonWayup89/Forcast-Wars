import SwiftUI

struct ConstellationView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        HStack(spacing: 0) {
            // Left: Constellation Network
            ConstellationNetworkView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // Right: Side Panels
            VStack(spacing: 16) {
                LiveDebateFeedPanel(onViewAllDebates: nil, onEnterDebate: nil)
                    .frame(height: 380)
                
                LegacyAgentCommunicationsPanel()
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 340)
            .padding(.trailing, 16)
            .padding(.vertical, 16)
        }
        .background(FWColors.backgroundGradient)
    }
}

// MARK: - Constellation Network

struct ConstellationNetworkView: View {
    @EnvironmentObject var appState: AppState
    @State private var pulseScale: CGFloat = 1.0
    
    let constellations: [LegacyConstellationData] = [
        LegacyConstellationData(name: "RESEARCH", subtitle: "24 Agents", color: FWColors.researchConstellation, angle: 210, distance: 200, icon: "magnifyingglass"),
        LegacyConstellationData(name: "INTELLIGENCE", subtitle: "18 Agents", color: FWColors.intelligenceConstellation, angle: 330, distance: 180, icon: "brain.head.profile"),
        LegacyConstellationData(name: "DEBATE ARENA", subtitle: "14 Active", color: FWColors.debateConstellation, angle: 30, distance: 160, icon: "bubble.left.and.bubble.right"),
        LegacyConstellationData(name: "CONTENT", subtitle: "22 Agents", color: FWColors.contentConstellation, angle: 90, distance: 220, icon: "doc.text"),
        LegacyConstellationData(name: "STRATEGY", subtitle: "16 Agents", color: FWColors.strategyConstellation, angle: 150, distance: 190, icon: "chess"),
        LegacyConstellationData(name: "OPERATIONS", subtitle: "19 Agents", color: FWColors.operationsConstellation, angle: 270, distance: 170, icon: "gearshape.2")
    ]
    
    var body: some View {
        ZStack {
            // Background grid
            ConstellationGrid()
            
            // Connection lines from center to constellations
            ForEach(constellations) { constellation in
                ConstellationConnectionLine(
                    color: constellation.color,
                    angle: constellation.angle,
                    length: constellation.distance
                )
            }
            
            // Constellation nodes
            ForEach(constellations) { constellation in
                LegacyConstellationNode(
                    data: constellation,
                    position: CGPoint(
                        x: 400 + cos(deg2rad(constellation.angle)) * constellation.distance,
                        y: 300 + sin(deg2rad(constellation.angle)) * constellation.distance
                    )
                )
            }
            
            // Center HERMES Core
            HermesCoreView()
                .position(x: 400, y: 300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                pulseScale = 1.1
            }
        }
    }
    
    private func deg2rad(_ degrees: Double) -> Double {
        degrees * .pi / 180
    }
}

struct LegacyConstellationData: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let color: Color
    let angle: Double
    let distance: Double
    let icon: String
}

struct ConstellationConnectionLine: View {
    let color: Color
    let angle: Double
    let length: Double
    
    var body: some View {
        let startX: Double = 400
        let startY: Double = 300
        let endX = startX + cos(deg2rad(angle)) * length
        let endY = startY + sin(deg2rad(angle)) * length
        
        Path { path in
            path.move(to: CGPoint(x: startX, y: startY))
            path.addLine(to: CGPoint(x: endX, y: endY))
        }
        .stroke(
            LinearGradient(
                colors: [color.opacity(0.8), color.opacity(0.2)],
                startPoint: .leading,
                endPoint: .trailing
            ),
            lineWidth: 2
        )
        .shadow(color: color.opacity(0.5), radius: 4, x: 0, y: 0)
    }
    
    private func deg2rad(_ degrees: Double) -> Double {
        degrees * .pi / 180
    }
}

struct LegacyConstellationNode: View {
    let data: LegacyConstellationData
    let position: CGPoint
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 8) {
            // Node circle with agents
            ZStack {
                // Outer glow
                Circle()
                    .fill(data.color.opacity(0.3))
                    .frame(width: isHovered ? 90 : 80, height: isHovered ? 90 : 80)
                    .blur(radius: 20)
                
                // Main node
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [data.color.opacity(0.8), data.color.opacity(0.4)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 40
                        )
                    )
                    .frame(width: 70, height: 70)
                    .overlay(
                        Circle()
                            .stroke(data.color.opacity(0.8), lineWidth: 2)
                    )
                    .shadow(color: data.color.opacity(0.6), radius: isHovered ? 15 : 10, x: 0, y: 0)
                
                // Icon
                Image(systemName: data.icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
                
                // Connected agent dots
                ForEach(0..<5) { i in
                    let angle = Double(i) * 72 * .pi / 180
                    Circle()
                        .fill(data.color)
                        .frame(width: 8, height: 8)
                        .offset(
                            x: cos(angle) * 45,
                            y: sin(angle) * 45
                        )
                }
            }
            
            // Label
            VStack(spacing: 2) {
                Text(data.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(data.color)
                    .tracking(1)
                
                Text(data.subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.textMuted)
            }
        }
        .position(position)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

struct HermesCoreView: View {
    @State private var pulseScale: CGFloat = 1.0
    @State private var rotation: Double = 0
    
    var body: some View {
        ZStack {
            // Outer rings
            ForEach(0..<3) { i in
                Circle()
                    .stroke(FWColors.cyan.opacity(0.3 - Double(i) * 0.1), lineWidth: 1)
                    .frame(width: 100 + Double(i) * 30, height: 100 + Double(i) * 30)
            }
            
            // Rotating ring
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [FWColors.cyan.opacity(0), FWColors.cyan, FWColors.cyan.opacity(0)],
                        center: .center
                    ),
                    lineWidth: 3
                )
                .frame(width: 120, height: 120)
                .rotationEffect(.degrees(rotation))
            
            // Core glow
            Circle()
                .fill(FWColors.cyan.opacity(0.4))
                .frame(width: 80, height: 80)
                .blur(radius: 20)
                .scaleEffect(pulseScale)
            
            // Core
            Circle()
                .fill(
                    RadialGradient(
                        colors: [FWColors.cyanGlow, FWColors.cyan],
                        center: .center,
                        startRadius: 0,
                        endRadius: 35
                    )
                )
                .frame(width: 60, height: 60)
                .overlay(
                    Circle()
                        .stroke(FWColors.cyanGlow, lineWidth: 2)
                )
                .shadow(color: FWColors.cyanGlow.opacity(0.8), radius: 20, x: 0, y: 0)
            
            // HERMES text
            VStack(spacing: 2) {
                Text("HERMES")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .tracking(2)
                
                Text("Orchestrator Core: 100%")
                    .font(.system(size: 9))
                    .foregroundColor(FWColors.textMuted)
            }
            .offset(y: 55)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                pulseScale = 1.1
            }
            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        }
    }
}

struct ConstellationGrid: View {
    var body: some View {
        Canvas { context, size in
            let gridSpacing: CGFloat = 40
            
            // Draw horizontal lines
            for y in stride(from: 0, to: size.height, by: gridSpacing) {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                
                context.stroke(
                    path,
                    with: .color(FWColors.cyan.opacity(0.05)),
                    lineWidth: 0.5
                )
            }
            
            // Draw vertical lines
            for x in stride(from: 0, to: size.width, by: gridSpacing) {
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                
                context.stroke(
                    path,
                    with: .color(FWColors.cyan.opacity(0.05)),
                    lineWidth: 0.5
                )
            }
        }
    }
}

// MARK: - Live Debate Feed Panel

struct LegacyLiveDebateFeedPanel: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 16) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("LIVE DEBATE FEED")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(FWColors.textMuted)
                        .tracking(1)
                    
                    Spacer()
                    
                    Button("View All Debates →") {
                        // Navigate to debates
                    }
                    .font(.system(size: 10))
                    .foregroundColor(FWColors.cyan)
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.bottom, 12)
                
                // Featured debate
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Will AGI arrive before 2032?")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Spacer()
                        
                        StatusBadge(status: "Round 3: Rebuttal", color: FWColors.orange)
                    }
                    
                    // Agent matchup
                    HStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(FWColors.blue)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(.white)
                                )
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Athena")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                                Text("78% Confidence")
                                    .font(.system(size: 9))
                                    .foregroundColor(FWColors.blue)
                            }
                        }
                        
                        Text("VS")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(FWColors.textMuted)
                        
                        HStack(spacing: 6) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Prometheus")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(FWColors.textSecondary)
                                Text("62% Confidence")
                                    .font(.system(size: 9))
                                    .foregroundColor(FWColors.orange)
                            }
                            
                            Circle()
                                .fill(FWColors.orange)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(.white)
                                )
                        }
                    }
                }
                .padding(12)
                .background(FWColors.glassBackground)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(FWColors.glassBorderHover, lineWidth: 1)
                )
                
                // Recent activity
                VStack(spacing: 8) {
                    ForEach(0..<5) { i in
                        ActivityRow(
                            icon: activityData[i].icon,
                            color: activityData[i].color,
                            text: activityData[i].text,
                            time: activityData[i].time
                        )
                    }
                }
                .padding(.top, 12)
                
                Spacer()
                
                // Enter button
                GlassButton(title: "Enter Debate Arena →", icon: "arrow.right", variant: .primary) {
                    // Navigate
                }
            }
        }
    }
    
    private let activityData: [(icon: String, color: Color, text: String, time: String)] = [
        ("checkmark.circle.fill", FWColors.blue, "Athena presented new evidence", "2m ago"),
        ("exclamationmark.triangle.fill", FWColors.orange, "Prometheus challenged assumption", "2m ago"),
        ("checkmark.shield.fill", FWColors.green, "FactAgent verified 3 claims", "1m ago"),
        ("arrow.up.forward", FWColors.violet, "JudgeAgent updated scores", "30s ago"),
        ("bubble.left.fill", FWColors.cyan, "Athena rebutted with data", "10s ago")
    ]
}

struct ActivityRow: View {
    let icon: String
    let color: Color
    let text: String
    let time: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
                .frame(width: 20)
            
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(FWColors.textSecondary)
                .lineLimit(1)
            
            Spacer()
            
            Text(time)
                .font(.system(size: 9))
                .foregroundColor(FWColors.textMuted)
        }
    }
}

// MARK: - Agent Communications Panel

struct LegacyAgentCommunicationsPanel: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 16) {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("AGENT COMMUNICATIONS")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(FWColors.textMuted)
                        .tracking(1)
                    
                    Spacer()
                    
                    Button("×") {
                        // Close
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(FWColors.textMuted)
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.bottom, 12)
                
                // Message list
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(communicationData) { comm in
                            LegacyCommunicationRow(data: comm)
                        }
                    }
                }
            }
        }
    }
    
    private let communicationData: [CommunicationData] = [
        CommunicationData(from: "Athena", to: "FactAgent", message: "Verifying statistical claim...", time: "2s", color: FWColors.blue),
        CommunicationData(from: "FactAgent", to: "Athena", message: "Claim verified. Source: arXiv:2401.1234", time: "2s", color: FWColors.green),
        CommunicationData(from: "Prometheus", to: "Athena", message: "Correlation ≠ Causation", time: "3s", color: FWColors.orange),
        CommunicationData(from: "Athena", to: "Prometheus", message: "Addressing causation in point 4...", time: "4s", color: FWColors.blue),
        CommunicationData(from: "JudgeAgent", to: "Both", message: "Evaluating rebuttals...", time: "5s", color: FWColors.violet)
    ]
}

struct CommunicationData: Identifiable {
    let id = UUID()
    let from: String
    let to: String
    let message: String
    let time: String
    let color: Color
}

struct LegacyCommunicationRow: View {
    let data: CommunicationData
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            // Direction indicator
            VStack(spacing: 2) {
                Circle()
                    .fill(data.color)
                    .frame(width: 8, height: 8)
                
                Path { path in
                    path.move(to: CGPoint(x: 4, y: 0))
                    path.addLine(to: CGPoint(x: 4, y: 20))
                }
                .stroke(data.color.opacity(0.5), lineWidth: 1)
                .frame(width: 8, height: 20)
                
                Image(systemName: "arrow.down")
                    .font(.system(size: 8))
                    .foregroundColor(data.color)
            }
            .frame(width: 16)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(data.from)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(data.color)
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 8))
                        .foregroundColor(FWColors.textMuted)
                    
                    Text(data.to)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(FWColors.textSecondary)
                    
                    Spacer()
                    
                    Text(data.time)
                        .font(.system(size: 9))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Text(data.message)
                    .font(.system(size: 11))
                    .foregroundColor(FWColors.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding(8)
        .background(FWColors.glassBackground)
        .cornerRadius(8)
    }
}

