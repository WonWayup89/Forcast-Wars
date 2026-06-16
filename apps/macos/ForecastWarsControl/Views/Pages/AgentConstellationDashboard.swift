import SwiftUI

// MARK: - Models

struct AgentNode: Identifiable {
    let id = UUID()
    let name: String
    let role: String
    let position: CGPoint
    let color: Color
    let size: CGFloat
    let isActive: Bool
}

struct AgentMessage: Identifiable {
    let id = UUID()
    let from: String
    let to: String
    let text: String
    let secondsAgo: Int
    let color: Color
}

struct DebateItem: Identifiable {
    let id = UUID()
    let title: String
    let leftAgent: String
    let rightAgent: String
    let leftConfidence: Int
    let rightConfidence: Int
    let round: String
}

// MARK: - Main View

struct AgentConstellationDashboard: View {
    @EnvironmentObject var appState: AppState
    @State private var pulse = false
    @State private var selectedCluster: String? = nil
    @State private var searchText = ""
    @State private var selectedTab = "Constellation"
    @State private var showingAgentDetail: String? = nil
    @State private var showingDebateDetail: String? = nil
    @State private var showingTaskDetail: ActiveTask? = nil
    @State private var showLaunchDebate = false
    
    var body: some View {
        ZStack {
            BackgroundSpaceView()
            
            VStack(spacing: 0) {
                topBar
                
                // Agent OS status banner
                if !appState.isAgentOSRunning {
                    HStack {
                        Image(systemName: "cpu")
                        Text("AGENT OS INITIALIZING...")
                            .font(.caption.bold())
                        Text("(Loading local components)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .background(.orange.opacity(0.2))
                }
                
                HStack(spacing: 12) {
                    sidebar
                    
                    mainContent
                        .frame(minWidth: 820, maxWidth: .infinity, maxHeight: .infinity)
                    
                    if selectedTab == "Constellation" {
                        rightPanel
                    }
                }
                .padding(12)
                
                bottomPanel
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }
        }
        .foregroundStyle(.white)
        .sheet(isPresented: $showLaunchDebate) {
            LaunchDebateView()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Top Bar

extension AgentConstellationDashboard {
    private var topBar: some View {
        HStack(spacing: 18) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(.blue.opacity(0.25))
                    Image(systemName: "sparkles")
                        .foregroundStyle(.cyan)
                }
                .frame(width: 42, height: 42)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Arkhe AgentOS")
                        .font(.title2.bold())
                    Text("The Constellation")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            
            searchBar
            
            Spacer()
            
            StatusCard(title: "System Health", value: "\(appState.systemHealth)%", color: appState.systemHealth > 95 ? .green : .orange) {
                showSystemHealthDetail()
            }
            StatusCard(title: "Active Agents", value: "\(appState.agentCount)", color: .blue) {
                selectedTab = "Agents"
            }
            StatusCard(title: "Debates Live", value: "\(appState.debatesLive)", color: .purple) {
                selectedTab = "Debates"
            }
            StatusCard(title: "Tasks Running", value: "\(appState.tasksRunning)", color: .orange) {
                showTasksOverview()
            }
            
            HStack(spacing: 10) {
                Circle()
                    .fill(.blue.opacity(0.25))
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: "brain.head.profile").foregroundStyle(.cyan))
                
                VStack(alignment: .leading) {
                    Text("Hermes")
                        .font(.headline)
                    Text("Chief Orchestrator")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.black.opacity(0.45))
    }
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.white.opacity(0.45))
            TextField("Search agents, topics, or tasks...", text: $searchText)
                .textFieldStyle(.plain)
                .foregroundStyle(.white)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.45))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(width: 360, height: 42)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        )
        .onSubmit {
            performSearch()
        }
    }
    
    private func performSearch() {
        print("Searching for: \(searchText)")
        // Would filter agents/debates/tasks based on searchText
        addEvent("Search performed: '\(searchText)'")
    }
}

// MARK: - Main Content

extension AgentConstellationDashboard {
    @ViewBuilder
    private var mainContent: some View {
        switch selectedTab {
        case "Constellation":
            ConstellationMapView(
                pulse: $pulse,
                selectedCluster: $selectedCluster,
                agentCount: appState.agentCount,
                debatesLive: appState.debatesLive,
                isConnected: appState.isAgentOSRunning
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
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
}

// MARK: - Sidebar

extension AgentConstellationDashboard {
    private var sidebar: some View {
        VStack(spacing: 8) {
            SidebarItem(icon: "sparkles", title: "Constellation", subtitle: "Live Overview", active: selectedTab == "Constellation") {
                selectedTab = "Constellation"
            }
            SidebarItem(icon: "bubble.left.and.bubble.right", title: "Debates", subtitle: "Active Wars", active: selectedTab == "Debates") {
                selectedTab = "Debates"
                showDebatesView()
            }
            
            // Quick Launch Debate Button
            Button(action: { showLaunchDebate = true }) {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                    Text("Launch Debate")
                        .font(.system(size: 14, weight: .medium))
                    Spacer()
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [FWColors.cyan, FWColors.violet],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 4)
            SidebarItem(icon: "person.3", title: "Agents", subtitle: "All Agents", active: selectedTab == "Agents") {
                selectedTab = "Agents"
                showAgentsView()
            }
            SidebarItem(icon: "brain", title: "Memory", subtitle: "Knowledge Core", active: selectedTab == "Memory") {
                selectedTab = "Memory"
                showMemoryView()
            }
            SidebarItem(icon: "shield", title: "Missions", subtitle: "Active Tasks", active: selectedTab == "Missions") {
                selectedTab = "Missions"
                showMissionsView()
            }
            SidebarItem(icon: "lock.doc", title: "Vault", subtitle: "Secure Storage", active: selectedTab == "Vault") {
                selectedTab = "Vault"
                showVaultView()
            }
            SidebarItem(icon: "chart.xyaxis.line", title: "Analytics", subtitle: "System Insights", active: selectedTab == "Analytics") {
                selectedTab = "Analytics"
                showAnalyticsView()
            }
            SidebarItem(icon: "gear", title: "Settings", subtitle: "Configuration", active: selectedTab == "Settings") {
                selectedTab = "Settings"
                showSettingsView()
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Text("AGENT OS")
                    .font(.headline)
                    .foregroundStyle(.cyan)
                
                Circle()
                    .fill(appState.agentOSStatus.color.opacity(0.2))
                    .frame(width: 88, height: 88)
                    .overlay(
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 38))
                            .foregroundStyle(appState.agentOSStatus.color)
                    )
                    .shadow(color: appState.agentOSStatus.color.opacity(0.6), radius: 18)
                
                Text("Running \(appState.agentCount) agents locally with \(appState.modelRouter.getAvailableProviders().count) AI providers")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                
                Text(appState.agentOSStatus.rawValue)
                    .font(.caption.bold())
                    .foregroundStyle(appState.agentOSStatus.color)
            }
            .padding()
            .background(.white.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .frame(width: 190)
        .padding(10)
        .background(.black.opacity(0.42))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Right Panel

extension AgentConstellationDashboard {
    private var rightPanel: some View {
        VStack(spacing: 12) {
            liveDebateFeed
            communicationsFeed
        }
        .frame(width: 360)
    }
    
    private var liveDebateFeed: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("LIVE DEBATE FEED")
                    .font(.caption.bold())
                Spacer()
                Button {
                    showAllDebates()
                } label: {
                    Text("View All")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
            }
            
            ForEach(appState.liveDebates) { debate in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(debate.title)
                            .font(.headline)
                        Spacer()
                        Text(debate.round)
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(.orange.opacity(0.25))
                            .clipShape(Capsule())
                    }
                    
                    HStack {
                        AgentFace(name: debate.leftAgent, color: .blue) {
                            showingAgentDetail = debate.leftAgent
                        }
                        Spacer()
                        Text("VS")
                            .font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.55))
                        Spacer()
                        AgentFace(name: debate.rightAgent, color: .orange) {
                            showingAgentDetail = debate.rightAgent
                        }
                    }
                    
                    HStack {
                        VStack(alignment: .leading) {
                            Text(debate.leftAgent)
                                .foregroundStyle(.blue)
                            Text("\(debate.leftConfidence)% Confidence")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(debate.rightAgent)
                                .foregroundStyle(.orange)
                            Text("\(debate.rightConfidence)% Confidence")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    
                    Button {
                        showingDebateDetail = debate.roomId
                        appState.enterDebateArena(debateId: debate.roomId)
                    } label: {
                        HStack {
                            Spacer()
                            Text("Enter Debate Arena")
                            Image(systemName: "arrow.right")
                            Spacer()
                        }
                        .padding(.vertical, 10)
                        .background(.blue.opacity(0.22))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .background(.white.opacity(0.055))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(.white.opacity(0.08))
                )
            }
        }
        .padding()
        .background(.black.opacity(0.42))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private var communicationsFeed: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AGENT COMMUNICATIONS")
                .font(.caption.bold())
            
            ForEach(appState.agentMessages) { message in
                Button {
                    print("Viewing conversation: \(message.from) → \(message.to)")
                    addEvent("Viewed message from \(message.from)")
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(message.color.opacity(0.25))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Image(systemName: "bolt.horizontal")
                                    .font(.caption)
                                    .foregroundStyle(message.color)
                            )
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(message.from) → \(message.to)")
                                .font(.caption.bold())
                                .foregroundStyle(message.color)
                            Text(message.text)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        
                        Spacer()
                        
                        Text("\(message.secondsAgo)s")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.35))
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.black.opacity(0.42))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Bottom Panel

extension AgentConstellationDashboard {
    private var bottomPanel: some View {
        HStack(spacing: 12) {
            PanelBox(title: "ACTIVE TASKS", viewAllAction: { showAllTasks() }) {
                VStack(spacing: 10) {
                    ForEach(appState.activeTasks) { task in
                        TaskRow(name: task.name, detail: task.detail, progress: task.progress, color: task.color) {
                            showingTaskDetail = task
                        }
                    }
                }
            }
            
            PanelBox(title: "SYSTEM ACTIVITY", viewAllAction: { showSystemActivity() }) {
                VStack(alignment: .leading, spacing: 10) {
                    ActivityWave()
                        .frame(height: 84)
                    HStack {
                        MetricMini(title: "Messages / min", value: "\(appState.messagesPerMinute)")
                        MetricMini(title: "Tokens / min", value: appState.tokensPerMinute)
                        MetricMini(title: "Cost / min", value: appState.costPerMinute)
                        MetricMini(title: "Success Rate", value: appState.successRate)
                    }
                }
            }
            
            PanelBox(title: "RECENT EVENTS", viewAllAction: { showAllEvents() }) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(appState.systemEvents) { event in
                        LegacyEventRow(text: event.text, time: event.time) {
                            showEventDetail(event)
                        }
                    }
                }
            }
        }
        .frame(height: 210)
    }
}

// MARK: - Constellation Map

struct ConstellationMapView: View {
    @Binding var pulse: Bool
    @Binding var selectedCluster: String?
    let agentCount: Int
    let debatesLive: Int
    let isConnected: Bool
    
    private var clusters: [(name: String, color: Color, center: CGPoint, count: Int)] {
        [
            ("RESEARCH", .purple, CGPoint(x: 0.22, y: 0.28), min(24, agentCount / 5)),
            ("INTELLIGENCE", .green, CGPoint(x: 0.58, y: 0.24), min(18, agentCount / 7)),
            ("DEBATE ARENA", .orange, CGPoint(x: 0.78, y: 0.36), debatesLive),
            ("CONTENT", .blue, CGPoint(x: 0.22, y: 0.68), min(22, agentCount / 6)),
            ("STRATEGY", .yellow, CGPoint(x: 0.48, y: 0.76), min(16, agentCount / 8)),
            ("OPERATIONS", .pink, CGPoint(x: 0.72, y: 0.72), min(19, agentCount / 7))
        ]
    }
    
    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                drawStars(context: context, size: size)
                drawHermesConnections(context: context, size: size)
                drawClusters(context: context, size: size)
                drawHermes(context: context, size: size)
                drawCommunicationBeams(context: context, size: size)
            }
            .overlay(clusterLabels(in: geo.size))
            .overlay(hermesLabel(in: geo.size))
        }
        .background(
            LinearGradient(
                colors: [.black, Color(red: 0.02, green: 0.03, blue: 0.08), .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
    
    private func drawStars(context: GraphicsContext, size: CGSize) {
        for i in 0..<170 {
            let x = CGFloat((i * 73) % 1000) / 1000 * size.width
            let y = CGFloat((i * 41) % 700) / 700 * size.height
            let opacity = Double((i % 7) + 2) / 12.0
            let rect = CGRect(x: x, y: y, width: 1.5, height: 1.5)
            context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(opacity)))
        }
    }
    
    private func drawHermesConnections(context: GraphicsContext, size: CGSize) {
        let hermes = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        
        for cluster in clusters {
            let center = CGPoint(x: size.width * cluster.center.x, y: size.height * cluster.center.y)
            var path = Path()
            path.move(to: hermes)
            path.addLine(to: center)
            context.stroke(path, with: .color(cluster.color.opacity(0.18)), lineWidth: 1)
        }
    }
    
    private func drawCommunicationBeams(context: GraphicsContext, size: CGSize) {
        let hermes = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let debate = CGPoint(x: size.width * 0.78, y: size.height * 0.36)
        let research = CGPoint(x: size.width * 0.22, y: size.height * 0.28)
        let content = CGPoint(x: size.width * 0.22, y: size.height * 0.68)
        
        let activeLines: [(CGPoint, CGPoint, Color)] = [
            (hermes, debate, .orange),
            (research, hermes, .purple),
            (content, hermes, .blue),
            (debate, hermes, .orange)
        ]
        
        for line in activeLines {
            var path = Path()
            path.move(to: line.0)
            path.addLine(to: line.1)
            
            context.stroke(
                path,
                with: .color(line.2.opacity(pulse ? 0.85 : 0.25)),
                lineWidth: pulse ? 3 : 1.2
            )
        }
    }
    
    private func drawClusters(context: GraphicsContext, size: CGSize) {
        for cluster in clusters {
            let center = CGPoint(x: size.width * cluster.center.x, y: size.height * cluster.center.y)
            let radius: CGFloat = 95
            
            for i in 0..<cluster.count {
                let angle = Double(i) / Double(cluster.count) * Double.pi * 2
                let r = radius * CGFloat(0.35 + Double((i * 13) % 100) / 150)
                let point = CGPoint(
                    x: center.x + cos(angle) * r,
                    y: center.y + sin(angle) * r
                )
                
                var path = Path()
                path.move(to: center)
                path.addLine(to: point)
                context.stroke(path, with: .color(cluster.color.opacity(0.22)), lineWidth: 0.8)
                
                let nodeSize: CGFloat = i % 5 == 0 ? 18 : 9
                let rect = CGRect(
                    x: point.x - nodeSize / 2,
                    y: point.y - nodeSize / 2,
                    width: nodeSize,
                    height: nodeSize
                )
                
                context.fill(Path(ellipseIn: rect), with: .color(cluster.color.opacity(0.75)))
                context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.45)), lineWidth: 1)
            }
            
            let centerRect = CGRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40)
            context.fill(Path(ellipseIn: centerRect), with: .color(cluster.color.opacity(0.35)))
            context.stroke(Path(ellipseIn: centerRect), with: .color(cluster.color.opacity(0.95)), lineWidth: 2)
        }
    }
    
    private func drawHermes(context: GraphicsContext, size: CGSize) {
        let hermes = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let coreColor: Color = isConnected ? .cyan : .orange
        let opacity: Double = isConnected ? 0.95 : 0.5
        
        for i in 0..<4 {
            let radius = CGFloat(36 + i * 18) * (pulse && isConnected ? 1.08 : 0.92)
            let rect = CGRect(
                x: hermes.x - radius,
                y: hermes.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.stroke(Path(ellipseIn: rect), with: .color(coreColor.opacity(0.22)), lineWidth: 1)
        }
        
        let core = CGRect(x: hermes.x - 28, y: hermes.y - 28, width: 56, height: 56)
        context.fill(Path(ellipseIn: core), with: .color(coreColor.opacity(opacity)))
        context.stroke(Path(ellipseIn: core), with: .color(.white), lineWidth: 2)
    }
    
    private func clusterLabels(in size: CGSize) -> some View {
        ForEach(clusters, id: \.name) { cluster in
            VStack(spacing: 4) {
                Text(cluster.name)
                    .font(.headline.bold())
                    .foregroundStyle(cluster.color)
                Text("\(cluster.count) Agents")
                    .font(.caption)
                    .foregroundStyle(cluster.color.opacity(0.8))
            }
            .position(
                x: size.width * cluster.center.x,
                y: size.height * cluster.center.y + 74
            )
        }
    }
    
    private func hermesLabel(in size: CGSize) -> some View {
        VStack(spacing: 4) {
            Text("HERMES")
                .font(.largeTitle.bold())
                .foregroundStyle(isConnected ? .cyan : .orange)
            Text(isConnected ? "Orchestrator Core · 100%" : "Connecting...")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
        .position(x: size.width * 0.5, y: size.height * 0.5 - 92)
    }
}

// MARK: - Components

struct StatusCard: View {
    let title: String
    let value: String
    let color: Color
    let action: () -> Void
    @State private var isHovered = false
    
    init(title: String, value: String, color: Color, action: @escaping () -> Void = {}) {
        self.title = title
        self.value = value
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(color)
                Text(value)
                    .font(.headline.bold())
                    .foregroundStyle(color)
            }
            .frame(width: 112, height: 46)
            .background(isHovered ? .white.opacity(0.08) : .white.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct SidebarItem: View {
    let icon: String
    let title: String
    let subtitle: String
    let active: Bool
    let action: () -> Void
    @State private var isHovered = false
    
    init(icon: String, title: String, subtitle: String, active: Bool, action: @escaping () -> Void = {}) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.active = active
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .frame(width: 28, height: 28)
                    .background(active ? .blue.opacity(0.25) : (isHovered ? .white.opacity(0.1) : .white.opacity(0.06)))
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
                
                Spacer()
            }
            .padding(10)
            .background(active ? .blue.opacity(0.22) : (isHovered ? .white.opacity(0.05) : .clear))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct AgentFace: View {
    let name: String
    let color: Color
    let action: () -> Void
    @State private var isHovered = false
    
    init(name: String, color: Color, action: @escaping () -> Void = {}) {
        self.name = name
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Circle()
                    .fill(color.opacity(0.25))
                    .frame(width: 62, height: 62)
                    .overlay(
                        Image(systemName: "person.crop.circle.badge.checkmark")
                            .font(.system(size: 28))
                            .foregroundStyle(color)
                    )
                    .shadow(color: color.opacity(0.5), radius: isHovered ? 18 : 12)
                    .scaleEffect(isHovered ? 1.05 : 1.0)
                
                Text(name)
                    .font(.caption.bold())
                    .foregroundStyle(color)
            }
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct PanelBox<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    let viewAllAction: () -> Void
    @State private var isHovered = false
    
    init(title: String, viewAllAction: @escaping () -> Void = {}, @ViewBuilder content: () -> Content) {
        self.title = title
        self.viewAllAction = viewAllAction
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.caption.bold())
                Spacer()
                Button(action: viewAllAction) {
                    Text("View All")
                        .font(.caption2)
                        .foregroundStyle(isHovered ? .cyan : .blue)
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isHovered = hovering
                    }
                }
            }
            
            content
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.42))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct TaskRow: View {
    let name: String
    let detail: String
    let progress: Double
    let color: Color
    let action: () -> Void
    @State private var isHovered = false
    
    init(name: String, detail: String, progress: Double, color: Color, action: @escaping () -> Void = {}) {
        self.name = name
        self.detail = detail
        self.progress = progress
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                Circle()
                    .fill(color.opacity(0.22))
                    .frame(width: 26, height: 26)
                    .overlay(Image(systemName: "bolt.fill").font(.caption2).foregroundStyle(color))
                
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.caption)
                        .foregroundStyle(isHovered ? .white : .white.opacity(0.9))
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
                
                Spacer()
                
                ProgressView(value: progress)
                    .tint(color)
                    .frame(width: 70)
            }
            .background(isHovered ? .white.opacity(0.05) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct MetricMini: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.45))
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(.mint)
        }
        .frame(maxWidth: .infinity)
    }
}

struct LegacyEventRow: View {
    let text: String
    let time: String
    let action: () -> Void
    @State private var isHovered = false
    
    init(text: String, time: String, action: @escaping () -> Void = {}) {
        self.text = text
        self.time = time
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "checkmark.seal")
                    .foregroundStyle(.green)
                Text(text)
                    .font(.caption)
                    .foregroundStyle(isHovered ? .white : .white.opacity(0.9))
                Spacer()
                Text(time)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.4))
            }
            .background(isHovered ? .white.opacity(0.05) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct ActivityWave: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let now = timeline.date.timeIntervalSinceReferenceDate
                
                for line in 0..<4 {
                    var path = Path()
                    let color: Color = [.blue, .cyan, .purple, .orange][line]
                    
                    for x in stride(from: 0, through: size.width, by: 4) {
                        let progress = x / size.width
                        let y = size.height / 2
                        + sin(progress * 12 + now * 2 + Double(line)) * 18
                        + sin(progress * 28 + now + Double(line)) * 6
                        
                        if x == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    
                    context.stroke(path, with: .color(color.opacity(0.8)), lineWidth: 1.5)
                }
            }
        }
    }
}

struct BackgroundSpaceView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            RadialGradient(
                colors: [
                    .blue.opacity(0.22),
                    .purple.opacity(0.12),
                    .clear
                ],
                center: .center,
                startRadius: 20,
                endRadius: 900
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Navigation Helper Methods

extension AgentConstellationDashboard {
    private func showSystemHealthDetail() {
        addEvent("Viewed System Health details")
    }
    
    private func showTasksOverview() {
        selectedTab = "Missions"
        addEvent("Viewed Tasks Overview")
    }
    
    private func showAllTasks() {
        selectedTab = "Missions"
        addEvent("Viewed All Tasks")
    }
    
    private func showSystemActivity() {
        selectedTab = "Analytics"
        addEvent("Viewed System Activity")
    }
    
    private func showAllEvents() {
        addEvent("Viewed All Events")
    }
    
    private func showEventDetail(_ event: SystemEvent) {
        addEvent("Viewed event: \(event.text)")
    }
    
    private func showAllDebates() {
        selectedTab = "Debates"
        addEvent("Viewed All Debates")
    }
    
    private func showDebatesView() {
        addEvent("Navigated to Debates")
    }
    
    private func showAgentsView() {
        addEvent("Navigated to Agents")
    }
    
    private func showMemoryView() {
        addEvent("Navigated to Memory")
    }
    
    private func showMissionsView() {
        addEvent("Navigated to Missions")
    }
    
    private func showVaultView() {
        addEvent("Navigated to Vault")
    }
    
    private func showAnalyticsView() {
        addEvent("Navigated to Analytics")
    }
    
    private func showSettingsView() {
        addEvent("Navigated to Settings")
    }
    
    private func addEvent(_ text: String) {
        Task { @MainActor in
            appState.systemEvents.insert(SystemEvent(text: text, time: "now"), at: 0)
            if appState.systemEvents.count > 10 {
                appState.systemEvents.removeLast()
            }
        }
    }
}

// MARK: - Preview

#Preview {
    AgentConstellationDashboard()
        .frame(width: 1600, height: 1000)
        .environmentObject(AppState())
}
