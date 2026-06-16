import SwiftUI

// MARK: - Premium Agent Constellation Dashboard

struct AgentConstellationDashboardPremium: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    @State private var selectedTab = "Constellation"
    @State private var showLaunchDebate = false
    @State private var showAgentOSBanner = true
    
    // Pixel Perfect Mode - Set your mockup path here
    @State private var showPixelPerfect = false
    @State private var mockupOpacity: Double = 0.4
    private let mockupPath = "/Users/purduelaw/CascadeProjects/Forcast-Wars/apps/macos/ForecastWarsControl/reference-ui.png"
    
    var body: some View {
        ZStack {
            // Premium starfield background
            StarfieldBackground(
                starCount: 250,
                enableParallax: true,
                enableTwinkle: true,
                enableShootingStars: true
            )
            .ignoresSafeArea()
            
            // Main layout
            VStack(spacing: 0) {
                PremiumTopBar(
                    searchText: $searchText,
                    onSearchSubmit: { performSearch() },
                    onSystemHealthTap: { selectedTab = "Analytics" },
                    onAgentsTap: { selectedTab = "Agents" },
                    onDebatesTap: { selectedTab = "Debates" },
                    onTasksTap: { selectedTab = "Missions" }
                )
                .frame(height: 72)
                
                if !appState.isAgentOSRunning && showAgentOSBanner {
                    AgentOSBanner(onDismiss: { showAgentOSBanner = false })
                }
                
                HStack(spacing: 12) {
                    PremiumSidebar(
                        selectedTab: $selectedTab,
                        onLaunchDebate: { showLaunchDebate = true }
                    )
                    .frame(width: 202)
                    
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            mainContent
                                .frame(minWidth: 760, maxWidth: .infinity, maxHeight: .infinity)
                            
                            if selectedTab == "Constellation" {
                                rightPanels
                                    .transition(.move(edge: .trailing).combined(with: .opacity))
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        
                        SystemMetricsPanel(
                            onViewAllTasks: { selectedTab = "Missions" },
                            onViewAllEvents: { selectedTab = "Analytics" }
                        )
                        .frame(height: 180)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            
            // Pixel Perfect Mockup Overlay
            if showPixelPerfect, let image = NSImage(contentsOfFile: mockupPath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .opacity(mockupOpacity)
                    .blendMode(.normal)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            
            // Pixel Perfect Controls are intentionally hidden unless the overlay is enabled.
            #if DEBUG
            if showPixelPerfect {
                pixelPerfectControls
            }
            #endif
        }
        .foregroundStyle(.white)
        .sheet(isPresented: $showLaunchDebate) {
            LaunchDebateView()
        }
    }
    
    // MARK: - Pixel Perfect Controls
    
    private var pixelPerfectControls: some View {
        VStack {
            Spacer()
            
            HStack(spacing: 12) {
                // Toggle button
                Button(action: { showPixelPerfect.toggle() }) {
                    Image(systemName: showPixelPerfect ? "eye.fill" : "eye")
                        .font(.system(size: 14, weight: .medium))
                    Text(showPixelPerfect ? "Overlay ON" : "Overlay OFF")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.borderedProminent)
                .tint(showPixelPerfect ? .green : .gray)
                
                if showPixelPerfect {
                    Divider()
                        .frame(height: 24)
                    
                    // Opacity slider
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Opacity")
                            .font(.system(size: 9))
                        Slider(value: $mockupOpacity, in: 0...1)
                            .frame(width: 100)
                    }
                    
                    // Help text
                    Text("Align UI with mockup, then adjust code")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.leading, 8)
                }
                
                Spacer()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }
    
    // MARK: - Main Content
    
    @ViewBuilder
    private var mainContent: some View {
        switch selectedTab {
        case "Constellation":
            PremiumConstellationMap()
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        case "Debates":
            DebatesView()
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Agents":
            AgentsView()
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Memory":
            MemoryView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FWColors.backgroundGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Missions":
            MissionsView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FWColors.backgroundGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Vault":
            VaultView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FWColors.backgroundGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Analytics":
            AnalyticsView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FWColors.backgroundGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "NEX":
            NEXView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FWColors.backgroundGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        case "Settings":
            SettingsView()
                .clipShape(RoundedRectangle(cornerRadius: 18))
        default:
            EmptyStateView(
                icon: "questionmark.circle",
                title: "Unknown Section",
                subtitle: selectedTab
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FWColors.backgroundGradient)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }
    
    // MARK: - Right Panels
    
    private var rightPanels: some View {
        VStack(spacing: 12) {
            LiveDebateFeedPanel(
                onViewAllDebates: { selectedTab = "Debates" },
                onEnterDebate: { _ in selectedTab = "Debates" }
            )
            .frame(height: 455)
            
            AgentCommunicationsPanel(onClose: nil)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 405)
    }
    
    // MARK: - Search
    
    private func performSearch() {
        print("Searching for: \(searchText)")
        // Would filter agents/debates/tasks based on searchText
        // For now, just a placeholder
    }
}

// MARK: - Agent OS Banner

struct AgentOSBanner: View {
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "cpu")
                .font(.system(size: 16))
                .foregroundColor(.orange)
            
            Text("AGENT OS INITIALIZING...")
                .font(.caption.bold())
                .foregroundColor(.white)
            
            Text("(Loading local components)")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.orange.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}

// MARK: - Premium Constellation Map

struct PremiumConstellationMap: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedConstellation: String? = "DEBATE"
    @State private var beamPhase: CGFloat = 0
    
    private let constellations: [PremiumConstellationLayout] = [
        PremiumConstellationLayout(name: "RESEARCH", subtitle: "24 Agents", icon: "magnifyingglass", color: .purple, position: CGPoint(x: 0.22, y: 0.25), labelOffset: CGSize(width: -130, height: -22), nodeScale: 1.1),
        PremiumConstellationLayout(name: "INTELLIGENCE", subtitle: "18 Agents", icon: "brain.head.profile", color: .green, position: CGPoint(x: 0.63, y: 0.22), labelOffset: CGSize(width: 128, height: -10), nodeScale: 0.95),
        PremiumConstellationLayout(name: "DEBATE", subtitle: "14 Active", icon: "bubble.left.and.bubble.right", color: .orange, position: CGPoint(x: 0.82, y: 0.40), labelOffset: CGSize(width: 126, height: -44), nodeScale: 0.95),
        PremiumConstellationLayout(name: "CONTENT", subtitle: "22 Agents", icon: "doc.text", color: .blue, position: CGPoint(x: 0.25, y: 0.70), labelOffset: CGSize(width: -132, height: -12), nodeScale: 1.0),
        PremiumConstellationLayout(name: "STRATEGY", subtitle: "16 Agents", icon: "chess", color: .yellow, position: CGPoint(x: 0.50, y: 0.77), labelOffset: CGSize(width: -94, height: 50), nodeScale: 0.92),
        PremiumConstellationLayout(name: "OPERATIONS", subtitle: "19 Agents", icon: "gearshape.2", color: .pink, position: CGPoint(x: 0.73, y: 0.73), labelOffset: CGSize(width: 138, height: 28), nodeScale: 0.95)
    ]
    
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let center = CGPoint(x: size.width * 0.50, y: size.height * 0.52)
            let coreSize = min(size.width, size.height) * 0.16
            
            ZStack {
                PremiumConstellationGrid()
                    .opacity(0.16)
                
                RadialGradient(
                    colors: [Color.cyan.opacity(0.18), Color.blue.opacity(0.06), Color.clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: min(size.width, size.height) * 0.55
                )
                .blendMode(.screen)
                
                ForEach(constellations) { constellation in
                    ConstellationBeam(
                        from: center,
                        to: point(for: constellation, in: size),
                        color: constellation.color,
                        phase: beamPhase,
                        isActive: selectedConstellation == constellation.name
                    )
                }
                
                ForEach(constellations) { constellation in
                    PremiumConstellationCluster(
                        layout: constellation,
                        isActive: selectedConstellation == constellation.name
                    ) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            selectedConstellation = constellation.name
                        }
                    }
                    .position(point(for: constellation, in: size))
                    
                    ConstellationLabel(layout: constellation, isActive: selectedConstellation == constellation.name)
                        .position(labelPoint(for: constellation, in: size))
                }
                
                HERMESCorePremium(size: coreSize, pulse: true)
                    .position(center)
                    .zIndex(2)
            }
            .contentShape(Rectangle())
        }
        .background(Color.clear)
        .onAppear {
            withAnimation(.linear(duration: 2.8).repeatForever(autoreverses: false)) {
                beamPhase = 1
            }
        }
    }
    
    private func point(for constellation: PremiumConstellationLayout, in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * constellation.position.x, y: size.height * constellation.position.y)
    }
    
    private func labelPoint(for constellation: PremiumConstellationLayout, in size: CGSize) -> CGPoint {
        let base = point(for: constellation, in: size)
        return CGPoint(x: base.x + constellation.labelOffset.width, y: base.y + constellation.labelOffset.height)
    }
}

// MARK: - Premium Constellation Helpers

private struct PremiumConstellationLayout: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let icon: String
    let color: Color
    let position: CGPoint
    let labelOffset: CGSize
    let nodeScale: CGFloat
}

private struct PremiumConstellationCluster: View {
    let layout: PremiumConstellationLayout
    let isActive: Bool
    let onTap: () -> Void
    
    private let nodes: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: -48, y: -42), CGPoint(x: 42, y: -46), CGPoint(x: 70, y: 8),
        CGPoint(x: 34, y: 54), CGPoint(x: -34, y: 56), CGPoint(x: -76, y: 10), CGPoint(x: -20, y: -78),
        CGPoint(x: 88, y: -36), CGPoint(x: -92, y: -30), CGPoint(x: 3, y: 88), CGPoint(x: 62, y: 74)
    ]
    
    private let links: [(Int, Int)] = [
        (0, 1), (0, 2), (0, 3), (0, 4), (0, 5), (0, 6),
        (1, 2), (1, 7), (1, 9), (2, 3), (2, 8), (3, 4),
        (4, 5), (4, 11), (5, 6), (5, 10), (6, 9), (7, 8), (10, 11)
    ]
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                Canvas(opaque: false, colorMode: .linear) { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let scaledNodes = nodes.map { point in
                        CGPoint(
                            x: center.x + point.x * layout.nodeScale,
                            y: center.y + point.y * layout.nodeScale
                        )
                    }
                    
                    for link in links {
                        guard scaledNodes.indices.contains(link.0), scaledNodes.indices.contains(link.1) else { continue }
                        var path = Path()
                        path.move(to: scaledNodes[link.0])
                        path.addLine(to: scaledNodes[link.1])
                        context.stroke(path, with: .color(layout.color.opacity(isActive ? 0.45 : 0.26)), lineWidth: isActive ? 1.2 : 0.8)
                    }
                    
                    for (index, node) in scaledNodes.enumerated() {
                        let radius: CGFloat = index == 0 ? 16 : (index % 3 == 0 ? 6 : 4)
                        let nodeRect = CGRect(x: node.x - radius, y: node.y - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: nodeRect), with: .color(layout.color.opacity(index == 0 ? 0.38 : 0.22)))
                        context.stroke(Path(ellipseIn: nodeRect), with: .color(layout.color.opacity(index == 0 ? 0.95 : 0.76)), lineWidth: index == 0 ? 1.6 : 1)
                    }
                }
                .frame(width: 220, height: 190)
                .shadow(color: layout.color.opacity(isActive ? 0.75 : 0.45), radius: isActive ? 20 : 10)
                
                Circle()
                    .fill(Color.black.opacity(0.72))
                    .frame(width: 34, height: 34)
                    .overlay(Circle().stroke(layout.color.opacity(0.95), lineWidth: 1.2))
                    .shadow(color: layout.color.opacity(0.8), radius: isActive ? 14 : 8)
                    .overlay(
                        Image(systemName: layout.icon)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(layout.color)
                    )
            }
            .frame(width: 220, height: 190)
            .scaleEffect(isActive ? 1.06 : 1.0)
        }
        .buttonStyle(.plain)
        .help("\(layout.name.capitalized) constellation")
    }
}

private struct ConstellationLabel: View {
    let layout: PremiumConstellationLayout
    let isActive: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(layout.name)
                .font(.system(size: 15, weight: .bold, design: .rounded))
            Text(layout.name == "DEBATE" ? "ARENA" : "CONSTELLATION")
                .font(.system(size: 15, weight: .bold, design: .rounded))
            Text(layout.subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(layout.color.opacity(0.92))
        }
        .foregroundColor(layout.color)
        .shadow(color: layout.color.opacity(isActive ? 0.8 : 0.45), radius: isActive ? 10 : 5)
        .frame(width: 142, alignment: .leading)
    }
}

private struct ConstellationBeam: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color
    let phase: CGFloat
    let isActive: Bool
    
    var body: some View {
        ZStack {
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .stroke(color.opacity(0.22), style: StrokeStyle(lineWidth: isActive ? 1.2 : 0.8, lineCap: .round, dash: [2, 7]))
            
            ForEach(0..<3, id: \.self) { index in
                Path { path in
                    path.move(to: from)
                    path.addLine(to: to)
                }
                .trim(from: segmentStart(index), to: segmentEnd(index))
                .stroke(color.opacity(isActive ? 0.95 : 0.65), style: StrokeStyle(lineWidth: isActive ? 2.2 : 1.5, lineCap: .round))
                .shadow(color: color.opacity(0.75), radius: isActive ? 12 : 7)
            }
        }
    }
    
    private func segmentStart(_ index: Int) -> CGFloat {
        let value = phase + CGFloat(index) * 0.25
        return max(0, min(1, value.truncatingRemainder(dividingBy: 1) - 0.16))
    }
    
    private func segmentEnd(_ index: Int) -> CGFloat {
        let value = phase + CGFloat(index) * 0.25
        return max(0, min(1, value.truncatingRemainder(dividingBy: 1)))
    }
}

// MARK: - Premium Constellation Grid

struct PremiumConstellationGrid: View {
    var body: some View {
        Canvas(opaque: false, colorMode: .linear) { context, size in
            let spacing: CGFloat = 40
            
            // Horizontal lines
            for y in stride(from: 0, to: size.height, by: spacing) {
                let path = Path { path in
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                }
                context.stroke(path, with: .color(.white.opacity(0.1)), lineWidth: 0.5)
            }
            
            // Vertical lines
            for x in stride(from: 0, to: size.width, by: spacing) {
                let path = Path { path in
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                }
                context.stroke(path, with: .color(.white.opacity(0.1)), lineWidth: 0.5)
            }
        }
    }
}

// MARK: - Preview

#Preview("Premium Dashboard") {
    AgentConstellationDashboardPremium()
        .environmentObject(AppState())
}
