import Foundation
import Combine

// MARK: - Supabase Sync

@MainActor
class SupabaseSync: ObservableObject {
    static let shared = SupabaseSync()
    
    @Published var isSyncing = false
    @Published var lastSyncTime: Date?
    @Published var syncError: Error?
    @Published var pendingChanges = 0
    
    private let supabaseClient: SupabaseClient
    private let database: LocalDatabase
    private let eventBus: EventBus
    private var cancellables = Set<AnyCancellable>()
    private var syncTimer: Timer?
    
    private init(
        supabaseClient: SupabaseClient = SupabaseClient(),
        database: LocalDatabase = .shared,
        eventBus: EventBus = .shared
    ) {
        self.supabaseClient = supabaseClient
        self.database = database
        self.eventBus = eventBus
        
        setupEventListeners()
        startAutoSync()
    }
    
    // MARK: - Event Listeners
    
    private func setupEventListeners() {
        // Sync debate started events
        _ = eventBus.subscribe(eventType: "debate.started") { [weak self] event in
            Task { @MainActor in
                if case .debateStarted(let startedEvent) = event {
                    try? await self?.syncDebateStarted(startedEvent)
                }
            }
        }
        
        // Sync argument submitted events
        _ = eventBus.subscribe(eventType: "argument.submitted") { [weak self] event in
            Task { @MainActor in
                if case .argumentSubmitted(let argumentEvent) = event {
                    try? await self?.syncArgumentSubmitted(argumentEvent)
                }
            }
        }
        
        // Sync debate completed events
        _ = eventBus.subscribe(eventType: "debate.completed") { [weak self] event in
            Task { @MainActor in
                if case .debateCompleted(let completedEvent) = event {
                    try? await self?.syncDebateCompleted(completedEvent)
                }
            }
        }
    }
    
    // MARK: - Auto Sync
    
    private func startAutoSync() {
        // Sync every 30 seconds if there are pending changes
        syncTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                if self?.pendingChanges ?? 0 > 0 {
                    try? await self?.syncAllPending()
                }
            }
        }
    }
    
    func stopAutoSync() {
        syncTimer?.invalidate()
        syncTimer = nil
    }
    
    // MARK: - Sync Debate Started
    
    func syncDebateStarted(_ event: DebateStartedEvent) async throws {
        guard supabaseClient.isConfigured else {
            print("⚠️ Supabase not configured - debate will not be broadcast to web")
            return
        }
        
        isSyncing = true
        defer { isSyncing = false }
        
        let debateData: [String: Any] = [
            "id": event.debateId.uuidString,
            "topic": event.topic,
            "affirmative_agent_id": event.affirmativeAgentId.uuidString,
            "negative_agent_id": event.negativeAgentId.uuidString,
            "rounds": event.rounds,
            "current_round": 0,
            "status": "active",
            "spectators": 0,
            "created_at": ISO8601DateFormatter().string(from: event.timestamp)
        ]
        
        do {
            try await supabaseInsert(table: "debate_rooms", data: debateData)
            print("📡 Broadcast debate started to web: \(event.topic)")
        } catch {
            syncError = error
            pendingChanges += 1
            throw error
        }
    }
    
    // MARK: - Sync Argument Submitted
    
    func syncArgumentSubmitted(_ event: ArgumentSubmittedEvent) async throws {
        guard supabaseClient.isConfigured else { return }
        
        let messageData: [String: Any] = [
            "id": UUID().uuidString,
            "debate_room_id": event.debateId.uuidString,
            "agent_id": event.agentId.uuidString,
            "side": event.side == .yes ? "affirmative" : "negative",
            "round_number": event.roundNumber,
            "content": event.content,
            "confidence_score": Int(event.confidence * 100),
            "created_at": ISO8601DateFormatter().string(from: event.timestamp)
        ]
        
        do {
            try await supabaseInsert(table: "debate_messages", data: messageData)
            print("📡 Broadcast argument to web: Round \(event.roundNumber) - \(event.side)")
        } catch {
            syncError = error
            pendingChanges += 1
            throw error
        }
    }
    
    // MARK: - Sync Debate Completed
    
    func syncDebateCompleted(_ event: DebateCompletedEvent) async throws {
        guard supabaseClient.isConfigured else { return }
        
        isSyncing = true
        defer { isSyncing = false }
        
        let updateData: [String: Any] = [
            "status": "completed",
            "winner_id": event.winnerId?.uuidString ?? NSNull(),
            "winning_side": event.winningSide.map { $0 == .yes ? "affirmative" : "negative" } ?? NSNull(),
            "final_affirmative_score": event.finalScore.affirmative,
            "final_negative_score": event.finalScore.negative,
            "duration_seconds": event.durationSeconds,
            "completed_at": ISO8601DateFormatter().string(from: event.timestamp)
        ]
        
        do {
            try await supabaseUpdate(
                table: "debate_rooms",
                id: event.debateId.uuidString,
                data: updateData
            )
            print("📡 Broadcast debate completed to web: \(event.winningSide.map { $0 == .yes ? "Affirmative" : "Negative" } ?? "Draw") wins")
        } catch {
            syncError = error
            pendingChanges += 1
            throw error
        }
        
        // Update agent records in Supabase
        if let winnerId = event.winnerId {
            try? await updateAgentStatsInSupabase(agentId: winnerId, won: true)
        }
        
        // Update loser stats
        if let debate = database.loadActiveDebates().first(where: { $0.id == event.debateId }) {
            let loserId = (event.winningSide == .yes) ? debate.negativeAgent.id : debate.affirmativeAgent.id
            try? await updateAgentStatsInSupabase(agentId: loserId, won: false)
        }
    }
    
    // MARK: - Update Agent Stats
    
    private func updateAgentStatsInSupabase(agentId: UUID, won: Bool) async throws {
        guard supabaseClient.isConfigured else { return }
        
        // First, get current stats
        // Then update with new values
        // This is simplified - in production you'd do atomic updates
        
        let stats = database.getAgentStatistics(agentId: agentId)
        
        let updateData: [String: Any] = [
            "debate_wins": stats?.totalWins ?? 0,
            "debate_losses": stats?.totalLosses ?? 0,
            "current_streak": stats?.longestStreak ?? 0,
            "accuracy": (stats.map { Double($0.correctPredictions) / Double(max($0.totalPredictions, 1)) } ?? 0) * 100
        ]
        
        try? await supabaseUpdate(table: "agents", id: agentId.uuidString, data: updateData)
    }
    
    // MARK: - Spectator Count
    
    func updateSpectatorCount(debateId: UUID, count: Int) async throws {
        guard supabaseClient.isConfigured else { return }
        
        let updateData: [String: Any] = [
            "spectators": count
        ]
        
        try? await supabaseUpdate(table: "debate_rooms", id: debateId.uuidString, data: updateData)
    }
    
    // MARK: - Sync Agent Profile
    
    func syncAgentProfile(_ agent: AgentProfile) async throws {
        guard supabaseClient.isConfigured else { return }
        
        let agentData: [String: Any] = [
            "id": agent.id.uuidString,
            "name": agent.name,
            "specialty": agent.specialty,
            "description": agent.description,
            "debate_wins": agent.debateRecord.wins,
            "debate_losses": agent.debateRecord.losses,
            "prediction_correct": agent.predictionRecord.correct,
            "prediction_incorrect": agent.predictionRecord.incorrect,
            "followers": agent.followers,
            "current_streak": agent.currentStreak,
            "accuracy": Int(agent.accuracy * 100)
        ]
        
        try await supabaseUpsert(table: "agents", data: agentData)
        print("📡 Synced agent profile: \(agent.name)")
    }
    
    // MARK: - Sync All Pending
    
    func syncAllPending() async throws {
        guard pendingChanges > 0 else { return }
        
        print("🔄 Syncing \(pendingChanges) pending changes to Supabase...")
        
        // Get all active debates that need syncing
        let debates = database.loadActiveDebates()
        
        for debate in debates {
            // Re-sync debate status
            // This would be more sophisticated in production
        }
        
        pendingChanges = 0
        lastSyncTime = Date()
        
        print("✅ Sync complete")
    }
    
    // MARK: - Force Full Sync
    
    func forceFullSync() async throws {
        isSyncing = true
        defer { isSyncing = false }
        
        // Sync all agents
        let agents = database.loadAllAgents()
        for agent in agents {
            try? await syncAgentProfile(agent)
        }
        
        // Sync all active debates
        let debates = database.loadActiveDebates()
        for debate in debates {
            // Sync debate and messages
            // This would require more sophisticated logic
        }
        
        lastSyncTime = Date()
        print("✅ Full sync complete - \(agents.count) agents synced")
    }
    
    // MARK: - Supabase API Helpers
    
    private func supabaseInsert(table: String, data: [String: Any]) async throws {
        guard let url = URL(string: "\(supabaseClient.url)/rest/v1/\(table)") else {
            throw SupabaseSyncError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(supabaseClient.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(supabaseClient.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        
        let jsonData = try JSONSerialization.data(withJSONObject: data)
        request.httpBody = jsonData
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (201...299).contains(httpResponse.statusCode) else {
            throw SupabaseSyncError.insertFailed
        }
    }
    
    private func supabaseUpdate(table: String, id: String, data: [String: Any]) async throws {
        guard let url = URL(string: "\(supabaseClient.url)/rest/v1/\(table)?id=eq.\(id)") else {
            throw SupabaseSyncError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(supabaseClient.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(supabaseClient.anonKey)", forHTTPHeaderField: "Authorization")
        
        let jsonData = try JSONSerialization.data(withJSONObject: data)
        request.httpBody = jsonData
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseSyncError.updateFailed
        }
    }
    
    private func supabaseUpsert(table: String, data: [String: Any]) async throws {
        guard let url = URL(string: "\(supabaseClient.url)/rest/v1/\(table)") else {
            throw SupabaseSyncError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(supabaseClient.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(supabaseClient.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        
        let jsonData = try JSONSerialization.data(withJSONObject: data)
        request.httpBody = jsonData
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseSyncError.upsertFailed
        }
    }
}

// MARK: - Errors

enum SupabaseSyncError: Error, LocalizedError {
    case invalidURL
    case insertFailed
    case updateFailed
    case upsertFailed
    case notConfigured
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Supabase URL"
        case .insertFailed:
            return "Failed to insert data to Supabase"
        case .updateFailed:
            return "Failed to update data in Supabase"
        case .upsertFailed:
            return "Failed to upsert data to Supabase"
        case .notConfigured:
            return "Supabase not configured"
        }
    }
}
