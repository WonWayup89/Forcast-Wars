import SwiftUI

// MARK: - Premium Agent Constellation Dashboard

struct AgentConstellationDashboardPremium: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    @State private var selectedTab = "Constellation"
    @State private var showLaunchDebate = false
    @State private var showAgentOSBanner = true
    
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
                // Premium top bar
                PremiumTopBar(
                    searchText: $searchText,
                    onSearchSubmit: { performSearch() },
                    onSystemHealthTap: { selectedTab = "Analytics" },
                    onAgentsTap: { selectedTab = "Agents" },
                    onDebatesTap: { selectedTab = "Debates" },
                    onTasksTap: { selectedTab = "Missions" }
                )
                
                // Agent OS status banner (if not running)
                if !appState.isAgentOSRunning && showAgentOSBanner {
                    AgentOSBanner(onDismiss: { showAgentOSBanner = false })
                }
                
                // Main content area
                HStack(spacing: 12) {
                    // Premium sidebar
                    PremiumSidebar(
                        selectedTab: $selectedTab,
                        onLaunchDebate: { showLaunchDebate = true }
                    )
                    
                    // Main content
                    mainContent
                        .frame(minWidth: 700, maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Right panels (only on Constellation tab)
                    if selectedTab == "Constellation" {
                        rightPanels
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                
                // Bottom metrics panel
                SystemMetricsPanel(
                    onViewAllTasks: { selectedTab = "Missions" },
                    onViewAllEvents: { selectedTab = "Analytics" }
                )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                    .frame(height: 180)
            }
        }
        .foregroundStyle(.white)
        .sheet(isPresented: $showLaunchDebate) {
            LaunchDebateView()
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
        VStack(spacing: 16) {
            LiveDebateFeedPanel(
                onViewAllDebates: { selectedTab = "Debates" },
                onEnterDebate: { _ in selectedTab = "Debates" }
            )
                .frame(height: 380)
            
            AgentCommunicationsPanel(onClose: nil)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 340)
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
    @State private var selectedConstellation: String? = nil
    
    let constellations: [ConstellationData] = [
        ConstellationData(name: "RESEARCH", subtitle: "24 Agents", icon: "magnifyingglass", color: .purple, angle: 210, distance: 280, agentCount: 24),
        ConstellationData(name: "INTELLIGENCE", subtitle: "18 Agents", icon: "brain.head.profile", color: .green, angle: 330, distance: 240, agentCount: 18),
        ConstellationData(name: "DEBATE", subtitle: "14 Active", icon: "bubble.left.and.bubble.right", color: .orange, angle: 45, distance: 200, agentCount: 14),
        ConstellationData(name: "CONTENT", subtitle: "22 Agents", icon: "doc.text", color: .blue, angle: 90, distance: 300, agentCount: 22),
        ConstellationData(name: "STRATEGY", subtitle: "16 Agents", icon: "chess", color: .yellow, angle: 150, distance: 260, agentCount: 16),
        ConstellationData(name: "OPERATIONS", subtitle: "19 Agents", icon: "gearshape.2", color: .pink, angle: 270, distance: 230, agentCount: 19)
    ]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Subtle grid overlay
                PremiumConstellationGrid()
                    .opacity(0.1)
                
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                
                // Connection lines (draw first so they're behind nodes)
                ForEach(Array(constellations.enumerated()), id: \.element.id) { _, constellation in
                    let angleRad = constellation.angle * .pi / 180
                    let nodeX = center.x + cos(angleRad) * constellation.distance
                    let nodeY = center.y + sin(angleRad) * constellation.distance
                    
                    return AnimatedConnectionLine(
                        from: center,
                        to: CGPoint(x: nodeX, y: nodeY),
                        color: constellation.color,
                        animated: true
                    )
                }
                
                // HERMES Core Hero (center) - larger size for hero effect
                HERMESCorePremium(size: min(geometry.size.width, geometry.size.height) * 0.18, pulse: true)
                    .position(center)
                
                // Constellation nodes
                ForEach(Array(constellations.enumerated()), id: \.element.id) { _, constellation in
                    let angleRad = constellation.angle * .pi / 180
                    let nodeX = center.x + cos(angleRad) * constellation.distance
                    let nodeY = center.y + sin(angleRad) * constellation.distance
                    
                    return ConstellationNodePremium(
                        name: constellation.name,
                        subtitle: constellation.subtitle,
                        icon: constellation.icon,
                        color: constellation.color,
                        position: CGPoint(x: nodeX, y: nodeY),
                        isActive: selectedConstellation == constellation.name
                    ) {
                        selectedConstellation = constellation.name
                        // Could trigger navigation or detail view
                    }
                }
            }
        }
        .background(Color.clear)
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
