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

// MARK: - AppState

class AppState: ObservableObject {
    // Connection Status
    @Published var isConnectedToHermes = false
    @Published var connectionStatus: ConnectionStatus = .disconnected
    @Published var systemHealth = 98
    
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
    private let hermesClient: HermesClient
    private let supabaseClient: SupabaseClient
    private var messageTimer: Timer?
    private var metricsTimer: Timer?
    
    init() {
        self.hermesClient = HermesClient()
        self.supabaseClient = SupabaseClient()
        
        setupInitialData()
        setupConnections()
        startSimulatedDataStream()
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
    
    private func setupConnections() {
        hermesClient.$isConnected
            .assign(to: &$isConnectedToHermes)
        
        hermesClient.$connectionStatus
            .assign(to: &$connectionStatus)
        
        // Listen for messages from Hermes
        hermesClient.onMessage { [weak self] message in
            self?.handleHermesMessage(message)
        }
        
        Task {
            await hermesClient.connect()
            // Only try to load real data if we have a valid Supabase key
            if !supabaseClient.isConfigured {
                print("Supabase not configured - running in demo mode")
                addDemoEvent("Running in demo mode - backend not connected")
            } else {
                await loadRealData()
            }
        }
    }
    
    private func loadRealData() async {
        // Load debates from Supabase
        await supabaseClient.fetchDebates { [weak self] debates in
            DispatchQueue.main.async {
                if !debates.isEmpty {
                    self?.activeDebates = debates
                    self?.debatesLive = debates.filter { $0.status == .inProgress || $0.status == .scheduled }.count
                    self?.addEvent("Connected to Supabase - loaded \(debates.count) debates")
                } else {
                    self?.addEvent("No debates found in database")
                }
            }
        }
        
        // Load agents from Supabase
        await supabaseClient.fetchAgents { [weak self] agents in
            DispatchQueue.main.async {
                if !agents.isEmpty {
                    self?.agents = agents
                    self?.agentCount = agents.count
                    self?.addEvent("Loaded \(agents.count) agents from database")
                }
            }
        }
        
        // Subscribe to realtime updates
        await supabaseClient.subscribeToDebates { [weak self] debates in
            DispatchQueue.main.async {
                self?.activeDebates = debates
                self?.updateLiveDebates(from: debates)
            }
        }
    }
    
    private func handleHermesMessage(_ message: HermesMessage) {
        DispatchQueue.main.async {
            switch message.payload.eventType {
            case "agent.message":
                if let content = message.payload.content,
                   let agentId = message.payload.agentId {
                    let newMessage = AgentCommMessage(
                        from: agentId,
                        to: message.payload.debateRoomId ?? "All",
                        text: content,
                        secondsAgo: 0,
                        color: .cyan
                    )
                    self.agentMessages.insert(newMessage, at: 0)
                    if self.agentMessages.count > 20 {
                        self.agentMessages.removeLast()
                    }
                }
                
            case "debate.updated":
                // Refresh debate data
                Task {
                    await self.loadRealData()
                }
                
            case "system.event":
                if let content = message.payload.content {
                    let event = SystemEvent(text: content, time: "now")
                    self.systemEvents.insert(event, at: 0)
                }
                
            default:
                break
            }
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
    
    func triggerAgentTurn(debateRoomId: String, agentId: String, side: DebateSide) {
        Task {
            await hermesClient.triggerAgentTurn(
                debateRoomId: debateRoomId,
                agentId: agentId,
                side: side
            )
        }
    }
    
    func pauseDebate(debateRoomId: String) {
        Task {
            await hermesClient.pauseDebate(debateRoomId: debateRoomId)
        }
    }
    
    func resumeDebate(debateRoomId: String) {
        Task {
            await hermesClient.resumeDebate(debateRoomId: debateRoomId)
        }
    }
    
    func enterDebateArena(debateId: String) {
        // Navigate to debate detail
        print("Entering debate arena: \(debateId)")
    }
    
    private func addEvent(_ text: String) {
        let event = SystemEvent(text: text, time: "now")
        systemEvents.insert(event, at: 0)
        if systemEvents.count > 10 {
            systemEvents.removeLast()
        }
    }
    
    private func addDemoEvent(_ text: String) {
        let event = SystemEvent(text: text, time: "now")
        systemEvents.insert(event, at: 0)
    }
    
    deinit {
        messageTimer?.invalidate()
        metricsTimer?.invalidate()
    }
}

enum ConnectionStatus: String {
    case connected = "Connected"
    case connecting = "Connecting..."
    case disconnected = "Disconnected"
    case error = "Error"
    
    var color: Color {
        switch self {
        case .connected: return FWColors.success
        case .connecting: return FWColors.warning
        case .disconnected: return FWColors.textMuted
        case .error: return FWColors.error
        }
    }
}
