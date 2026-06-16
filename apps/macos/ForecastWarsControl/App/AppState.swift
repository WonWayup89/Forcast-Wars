import SwiftUI
import Combine

// MARK: - Dashboard Data Models

struct ConstellationAgent: Identifiable {
    let id = UUID()
    let name: String
    let role: String
    let constellation: String
    let isActive: Bool
    let color: Color
}

struct AgentCommMessage: Identifiable {
    let id = UUID()
    let from: String
    let to: String
    let text: String
    let secondsAgo: Int
    let color: Color
}

struct LiveDebate: Identifiable {
    let id = UUID()
    let title: String
    let leftAgent: String
    let rightAgent: String
    let leftConfidence: Int
    let rightConfidence: Int
    let round: String
    let roomId: String
}

struct ActiveTask: Identifiable {
    let id = UUID()
    let name: String
    let detail: String
    let progress: Double
    let color: Color
}

struct SystemEvent: Identifiable {
    let id = UUID()
    let text: String
    let time: String
}

// MARK: - Agent OS Status

enum AgentOSStatus: String {
    case initializing = "Initializing"
    case running = "Running"
    case paused = "Paused"
    case error = "Error"
    
    var color: Color {
        switch self {
        case .initializing: return .yellow
        case .running: return .green
        case .paused: return .orange
        case .error: return .red
        }
    }
}

// MARK: - AppState

@MainActor
class AppState: ObservableObject {
    // Connection Status
    @Published var isAgentOSRunning = false
    @Published var agentOSStatus: AgentOSStatus = .initializing
    @Published var activeAgentCount = 0
    @Published var supabaseStatus: SupabaseConnectionStatus = .disconnected
    @Published var systemHealth = 98
    
    // Supabase Configuration
    var supabaseURL: String {
        UserDefaults.standard.string(forKey: "supabase_url") ?? SupabaseClient.defaultURL
    }
    
    var isConnectedToProduction: Bool {
        supabaseURL.contains("kowzjzizubqsdnajsubd") && supabaseStatus == .connected
    }
    
    // Constellation Data
    @Published var activeAgents: [ConstellationAgent] = []
    @Published var agentCount = 127
    @Published var debatesLive = 14
    @Published var tasksRunning = 23
    
    // Live Data
    @Published var liveDebates: [LiveDebate] = []
    @Published var agentMessages: [AgentCommMessage] = []
    @Published var activeTasks: [ActiveTask] = []
    @Published var systemEvents: [SystemEvent] = []
    
    // Legacy models
    @Published var activeDebates: [DebateRoom] = []
    @Published var agents: [Agent] = []
    @Published var recentMessages: [DebateMessage] = []
    
    // Activity metrics
    @Published var messagesPerMinute = 1847
    @Published var tokensPerMinute = "2.4M"
    @Published var costPerMinute = "$0.87"
    @Published var successRate = "98.6%"
    
    private var cancellables = Set<AnyCancellable>()
    private var supabaseClient: SupabaseClient
    private var messageTimer: Timer?
    private var metricsTimer: Timer?
    private var lastSupabaseReload: Date = .distantPast
    
    // MARK: - Embedded Agent OS Components
    
    @Published var agentRegistry: AgentRegistry
    @Published var debateEngine: DebateEngine
    @Published var modelRouter: EnhancedModelRouter
    @Published var localDatabase: LocalDatabase
    @Published var eventBus: EventBus
    @Published var supabaseSync: SupabaseSync
    @Published var nexController: NEXController
    
    init() {
        self.supabaseClient = SupabaseClient()

        // Initialize embedded Agent OS components using local variables to
        // avoid accessing self before all stored properties are initialized.
        let eb = EventBus.shared
        let db = LocalDatabase.shared
        let ar = AgentRegistry.shared
        let mr = EnhancedModelRouter(eventBus: eb)
        self.eventBus = eb
        self.localDatabase = db
        self.agentRegistry = ar
        self.modelRouter = mr
        self.debateEngine = DebateEngine(
            modelRouter: mr,
            agentRegistry: ar,
            eventBus: eb,
            database: db
        )
        self.supabaseSync = SupabaseSync.shared
        self.nexController = NEXController(eventBus: eb, database: db)
        
        setupInitialData()
        setupSupabaseConfiguration()
        setupAgentOS()
        setupEventListeners()
        startSimulatedDataStream()
    }
    
    // MARK: - Supabase Configuration
    
    private func setupSupabaseConfiguration() {
        // Configure Supabase with production credentials
        // These will be saved to UserDefaults and picked up by SupabaseClient
        let defaults = UserDefaults.standard
        
        // Only set if not already configured (user can override in Settings)
        if defaults.string(forKey: "supabase_url") == nil {
            defaults.set("https://kowzjzizubqsdnajsubd.supabase.co", forKey: "supabase_url")
        }
        
        if defaults.string(forKey: "supabase_key") == nil {
            // Using the publishable/anon key for client-side operations
            defaults.set("sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0", forKey: "supabase_key")
        }
        
        // Note: Service role key should only be used server-side
        // The web app uses it in API routes, not client-side
        
        addEvent("Supabase configured for Forecast Wars production")
    }
    
    // MARK: - Agent OS Setup (Local - No External Hermes)
    
    private func setupAgentOS() {
        // EventBus is the local communication backbone (replaces external Hermes)
        isAgentOSRunning = true
        agentOSStatus = .running
        
        // Load agents from local database
        Task {
            await agentRegistry.loadAgents()
            
            await MainActor.run {
                // Update UI with loaded agents
                agentCount = agentRegistry.agents.count
                activeAgentCount = agentRegistry.activeAgents
                addEvent("Agent OS initialized - \(agentRegistry.agents.count) agents loaded")
            }
        }
        
        // Check AI provider availability
        Task {
            let available = await modelRouter.checkAllProviders()
            let availableCount = available.values.filter { $0 }.count
            
            await MainActor.run {
                addEvent("\(availableCount) AI providers available")
            }
        }
        
        // Setup Supabase for web broadcast (not for internal communication)
        Task {
            await reloadSupabaseConfiguration()
        }
    }
    
    // MARK: - Event Listeners
    
    private func setupEventListeners() {
        // Listen for debate events to update UI
        _ = eventBus.subscribe(eventType: "debate.started") { [weak self] event in
            Task { @MainActor in
                if case .debateStarted(let startedEvent) = event {
                    self?.addEvent("Debate started: \(startedEvent.topic)")
                    self?.debatesLive += 1
                }
            }
        }
        
        _ = eventBus.subscribe(eventType: "debate.completed") { [weak self] event in
            Task { @MainActor in
                if case .debateCompleted(let completedEvent) = event {
                    self?.addEvent("Debate completed: \(completedEvent.winningSide.map { $0 == .yes ? "Affirmative" : "Negative" } ?? "Draw") wins")
                    self?.debatesLive = max(0, (self?.debatesLive ?? 0) - 1)
                }
            }
        }
        
        _ = eventBus.subscribe(eventType: "model.inference") { [weak self] event in
            Task { @MainActor in
                if case .modelInferenceCompleted(let inference) = event {
                    // Update cost metrics
                    let currentCost = Double(self?.costPerMinute.dropFirst() ?? "0") ?? 0
                    let newCost = currentCost + inference.costUsd
                    self?.costPerMinute = String(format: "$%.2f", newCost)
                }
            }
        }
    }
    
    private func setupInitialData() {
        // Initialize constellation agents
        activeAgents = [
            ConstellationAgent(name: "Athena", role: "Debater", constellation: "Debate", isActive: true, color: .blue),
            ConstellationAgent(name: "Prometheus", role: "Analyst", constellation: "Debate", isActive: true, color: .orange),
            ConstellationAgent(name: "FactAgent", role: "Verifier", constellation: "Research", isActive: true, color: .purple),
            ConstellationAgent(name: "JudgeAgent", role: "Arbiter", constellation: "Intelligence", isActive: true, color: .green),
        ]
        
        // Initialize live debate
        liveDebates = [
            LiveDebate(
                title: "Will AGI arrive before 2032?",
                leftAgent: "Athena",
                rightAgent: "Prometheus",
                leftConfidence: 78,
                rightConfidence: 62,
                round: "Round 3: Rebuttal",
                roomId: "debate-001"
            )
        ]
        
        // Initialize agent messages
        agentMessages = [
            AgentCommMessage(from: "Athena", to: "FactAgent", text: "Verifying statistical claim...", secondsAgo: 2, color: .blue),
            AgentCommMessage(from: "FactAgent", to: "Athena", text: "Claim verified. Source confidence 91%.", secondsAgo: 4, color: .green),
            AgentCommMessage(from: "Prometheus", to: "Athena", text: "Challenging causation assumption.", secondsAgo: 6, color: .orange),
            AgentCommMessage(from: "JudgeAgent", to: "Both", text: "Evaluating rebuttal strength.", secondsAgo: 9, color: .pink)
        ]
        
        // Initialize active tasks
        activeTasks = [
            ActiveTask(name: "Debate Moderation", detail: "AGI before 2032", progress: 0.78, color: .blue),
            ActiveTask(name: "Evidence Gathering", detail: "Quantum Computing", progress: 0.81, color: .cyan),
            ActiveTask(name: "Content Generation", detail: "Debate Summary", progress: 0.92, color: .green),
            ActiveTask(name: "Memory Consolidation", detail: "Agent Learnings", progress: 0.45, color: .yellow)
        ]
        
        // Initialize system events
        systemEvents = [
            SystemEvent(text: "New agent 'Hypatia' created", time: "2m ago"),
            SystemEvent(text: "Debate 'Elon Mars Colony' resolved", time: "5m ago"),
            SystemEvent(text: "Memory archived: 1.2K insights", time: "8m ago"),
            SystemEvent(text: "New constellation node activated", time: "10m ago")
        ]
    }
    
    
    func reloadSupabaseConfiguration() async {
        supabaseClient = SupabaseClient()
        await loadRealData()
    }
    
    private func loadRealData() async {
        guard supabaseClient.isConfigured else {
            supabaseStatus = .notConfigured
            addDemoEvent("Running in demo mode - Supabase not configured")
            return
        }
        
        supabaseStatus = .connecting
        
        do {
            let debates = try await supabaseClient.fetchDebates()
            activeDebates = debates
            debatesLive = debates.filter { $0.status == .inProgress || $0.status == .scheduled }.count
            updateLiveDebates(from: debates)
            addEvent(debates.isEmpty ? "Connected to Supabase - no debates found" : "Connected to Supabase - loaded \(debates.count) debates")
            
            let loadedAgents = try await supabaseClient.fetchAgents()
            if !loadedAgents.isEmpty {
                agents = loadedAgents
                agentCount = loadedAgents.count
                addEvent("Loaded \(loadedAgents.count) agents from database")
            }
            
            supabaseStatus = .connected
            
            await supabaseClient.subscribeToDebates { [weak self] debates in
                Task { @MainActor in
                    self?.activeDebates = debates
                    self?.updateLiveDebates(from: debates)
                }
            }
        } catch {
            supabaseStatus = .error
            addEvent("Supabase connection failed: \(error.localizedDescription)")
        }
    }
    
    private func updateLiveDebates(from debates: [DebateRoom]) {
        // Convert DebateRoom to LiveDebate
        var updatedDebates: [LiveDebate] = []
        for debate in debates {
            if debate.status == .inProgress || debate.status == .scheduled {
                let liveDebate = LiveDebate(
                    title: debate.prediction.title,
                    leftAgent: debate.affirmativeAgent.name,
                    rightAgent: debate.negativeAgent.name,
                    leftConfidence: Int(debate.affirmativeAgent.accuracyScore * 100),
                    rightConfidence: Int(debate.negativeAgent.accuracyScore * 100),
                    round: "Round \(debate.currentRound)",
                    roomId: debate.id
                )
                updatedDebates.append(liveDebate)
            }
        }
        self.liveDebates = updatedDebates.isEmpty ? self.liveDebates : updatedDebates
    }
    
    private func startSimulatedDataStream() {
        // Update metrics periodically
        metricsTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                // Fluctuate metrics slightly
                self?.messagesPerMinute += Int.random(in: -50...50)
                self?.systemHealth = max(95, min(100, (self?.systemHealth ?? 98) + Int.random(in: -1...1)))
            }
        }
        
        // Simulate incoming agent messages
        messageTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.simulateAgentActivity()
            }
        }
    }
    
    @MainActor
    private func simulateAgentActivity() {
        // Simulate new messages occasionally
        if Int.random(in: 0...3) == 0 {
            let agents = ["Athena", "Prometheus", "FactAgent", "JudgeAgent"]
            let messages = [
                "Analyzing new evidence...",
                "Cross-referencing sources...",
                "Updating confidence score...",
                "Processing rebuttal...",
                "Verifying claim accuracy..."
            ]
            let colors: [Color] = [.blue, .orange, .green, .pink]
            
            let newMessage = AgentCommMessage(
                from: agents.randomElement()!,
                to: agents.randomElement()!,
                text: messages.randomElement()!,
                secondsAgo: 0,
                color: colors.randomElement()!
            )
            agentMessages.insert(newMessage, at: 0)
            if agentMessages.count > 20 {
                agentMessages.removeLast()
            }
            
            // Update task progress
            for i in 0..<activeTasks.count {
                let newProgress = min(1.0, activeTasks[i].progress + Double.random(in: 0.01...0.05))
                activeTasks[i] = ActiveTask(
                    name: activeTasks[i].name,
                    detail: activeTasks[i].detail,
                    progress: newProgress,
                    color: activeTasks[i].color
                )
            }
        }
    }
    
    // MARK: - Debate Controls (Local Agent OS)
    
    func triggerAgentTurn(debateRoomId: String, agentId: String, side: DebateSide) {
        // Local debate engine - no external Hermes needed
        print("Triggering agent turn locally: \(agentId) for debate \(debateRoomId)")
        // The debate engine handles this internally via EventBus
    }
    
    func pauseDebate(debateRoomId: String) {
        guard let debateId = UUID(uuidString: debateRoomId) else { return }
        debateEngine.pauseDebate(id: debateId)
        addEvent("Paused debate: \(debateRoomId)")
    }
    
    func resumeDebate(debateRoomId: String) {
        guard let debateId = UUID(uuidString: debateRoomId) else { return }
        debateEngine.resumeDebate(id: debateId)
        addEvent("Resumed debate: \(debateRoomId)")
    }
    
    func stopDebate(debateRoomId: String) {
        guard let debateId = UUID(uuidString: debateRoomId) else { return }
        debateEngine.stopDebate(id: debateId)
        addEvent("Stopped debate: \(debateRoomId)")
    }
    
    func enterDebateArena(debateId: String) {
        // Navigate to debate detail
        print("Entering debate arena: \(debateId)")
    }
    
    @MainActor
    private func addEvent(_ text: String) {
        let event = SystemEvent(text: text, time: "now")
        systemEvents.insert(event, at: 0)
        if systemEvents.count > 10 {
            systemEvents.removeLast()
        }
    }
    
    @MainActor
    private func addDemoEvent(_ text: String) {
        let event = SystemEvent(text: text, time: "now")
        systemEvents.insert(event, at: 0)
    }
    
    deinit {
        messageTimer?.invalidate()
        metricsTimer?.invalidate()
    }
}

enum SupabaseConnectionStatus: String {
    case connected = "Connected"
    case connecting = "Connecting..."
    case disconnected = "Disconnected"
    case notConfigured = "Not Configured"
    case error = "Error"
    
    var color: Color {
        switch self {
        case .connected: return FWColors.success
        case .connecting: return FWColors.warning
        case .disconnected, .notConfigured: return FWColors.textMuted
        case .error: return FWColors.error
        }
    }
}

