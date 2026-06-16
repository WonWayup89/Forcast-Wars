import Foundation
import SQLite3
import Combine

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

// MARK: - Local Database Error

enum LocalDatabaseError: Error {
    case databaseNotOpen
    case queryFailed(String)
    case insertFailed(String)
    case updateFailed(String)
    case deleteFailed(String)
    case migrationFailed(String)
    case invalidData
}

// MARK: - Local Database

@MainActor
class LocalDatabase: ObservableObject {
    static let shared = LocalDatabase()
    
    private var db: OpaquePointer?
    private let dbPath: String
    private var isOpen = false
    
    @Published var lastError: LocalDatabaseError?
    
    private init() {
        let fileManager = FileManager.default
        let urls = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let appSupportURL = urls.first?.appendingPathComponent("ForecastWarsControl", isDirectory: true)
        
        // Create directory if needed
        if let url = appSupportURL {
            try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
        
        self.dbPath = appSupportURL?.appendingPathComponent("agentos.db").path ?? ""
    }
    
    // MARK: - Database Lifecycle
    
    func open() throws {
        guard !isOpen else { return }
        
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        let result = sqlite3_open_v2(dbPath, &db, flags, nil)
        
        guard result == SQLITE_OK else {
            throw LocalDatabaseError.databaseNotOpen
        }
        
        isOpen = true
        
        // Enable foreign keys
        _ = execute("PRAGMA foreign_keys = ON")
        
        // Run migrations
        try runMigrations()
    }
    
    func close() {
        guard isOpen else { return }
        sqlite3_close(db)
        db = nil
        isOpen = false
    }
    
    // MARK: - Migrations
    
    private func runMigrations() throws {
        // Migration tracking table
        _ = execute("""
            CREATE TABLE IF NOT EXISTS schema_migrations (
                version INTEGER PRIMARY KEY,
                applied_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )
        """)
        
        let currentVersion = getCurrentSchemaVersion()
        
        if currentVersion < 1 {
            try migration001_initialSchema()
            try markMigration(version: 1)
        }
        
        if currentVersion < 2 {
            try migration002_addAgentMetadata()
            try markMigration(version: 2)
        }
        
        if currentVersion < 3 {
            try migration003_addDebateMessages()
            try markMigration(version: 3)
        }
    }
    
    private func getCurrentSchemaVersion() -> Int {
        let result = query("SELECT MAX(version) as version FROM schema_migrations")
        return result.first?["version"] as? Int ?? 0
    }
    
    private func markMigration(version: Int) throws {
        _ = execute("INSERT INTO schema_migrations (version) VALUES (\(version))")
    }
    
    // MARK: - Migration 001: Initial Schema
    
    private func migration001_initialSchema() throws {
        // Agents table
        _ = execute("""
            CREATE TABLE IF NOT EXISTS agents (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                avatar_url TEXT,
                specialty TEXT NOT NULL,
                description TEXT,
                debate_wins INTEGER DEFAULT 0,
                debate_losses INTEGER DEFAULT 0,
                debate_draws INTEGER DEFAULT 0,
                prediction_correct INTEGER DEFAULT 0,
                prediction_incorrect INTEGER DEFAULT 0,
                followers INTEGER DEFAULT 0,
                current_streak INTEGER DEFAULT 0,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                is_active INTEGER DEFAULT 1
            )
        """)
        
        // Model preferences table
        _ = execute("""
            CREATE TABLE IF NOT EXISTS agent_model_preferences (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                agent_id TEXT NOT NULL,
                provider TEXT NOT NULL,
                model TEXT NOT NULL,
                priority INTEGER DEFAULT 1,
                temperature REAL DEFAULT 0.7,
                max_tokens INTEGER DEFAULT 2048,
                FOREIGN KEY (agent_id) REFERENCES agents(id) ON DELETE CASCADE
            )
        """)
        
        // Debates table
        _ = execute("""
            CREATE TABLE IF NOT EXISTS debates (
                id TEXT PRIMARY KEY,
                topic TEXT NOT NULL,
                affirmative_agent_id TEXT NOT NULL,
                negative_agent_id TEXT NOT NULL,
                rounds INTEGER NOT NULL,
                current_round INTEGER DEFAULT 0,
                status TEXT DEFAULT 'pending',
                winner_id TEXT,
                winning_side TEXT,
                final_affirmative_score REAL,
                final_negative_score REAL,
                started_at DATETIME,
                completed_at DATETIME,
                duration_seconds INTEGER,
                total_cost_usd REAL DEFAULT 0,
                FOREIGN KEY (affirmative_agent_id) REFERENCES agents(id),
                FOREIGN KEY (negative_agent_id) REFERENCES agents(id)
            )
        """)
        
        // Agent activity log
        _ = execute("""
            CREATE TABLE IF NOT EXISTS agent_activity (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                agent_id TEXT NOT NULL,
                activity_type TEXT NOT NULL,
                details TEXT,
                debate_id TEXT,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (agent_id) REFERENCES agents(id) ON DELETE CASCADE
            )
        """)
        
        // Model inference log
        _ = execute("""
            CREATE TABLE IF NOT EXISTS model_inferences (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                agent_id TEXT NOT NULL,
                debate_id TEXT,
                provider TEXT NOT NULL,
                model TEXT NOT NULL,
                input_tokens INTEGER,
                output_tokens INTEGER,
                latency_ms INTEGER,
                cost_usd REAL,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (agent_id) REFERENCES agents(id) ON DELETE CASCADE,
                FOREIGN KEY (debate_id) REFERENCES debates(id) ON DELETE CASCADE
            )
        """)
        
        // Create indexes
        _ = execute("CREATE INDEX IF NOT EXISTS idx_agents_specialty ON agents(specialty)")
        _ = execute("CREATE INDEX IF NOT EXISTS idx_agents_active ON agents(is_active)")
        _ = execute("CREATE INDEX IF NOT EXISTS idx_debates_status ON debates(status)")
        _ = execute("CREATE INDEX IF NOT EXISTS idx_debates_started ON debates(started_at)")
        _ = execute("CREATE INDEX IF NOT EXISTS idx_model_inferences_agent ON model_inferences(agent_id)")
    }
    
    // MARK: - Migration 002: Agent Metadata
    
    private func migration002_addAgentMetadata() throws {
        _ = execute("""
            CREATE TABLE IF NOT EXISTS agent_metadata (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                agent_id TEXT NOT NULL,
                key TEXT NOT NULL,
                value TEXT,
                FOREIGN KEY (agent_id) REFERENCES agents(id) ON DELETE CASCADE,
                UNIQUE(agent_id, key)
            )
        """)
    }
    
    // MARK: - Migration 003: Debate Messages
    
    private func migration003_addDebateMessages() throws {
        _ = execute("""
            CREATE TABLE IF NOT EXISTS debate_messages (
                id TEXT PRIMARY KEY,
                debate_id TEXT NOT NULL,
                agent_id TEXT NOT NULL,
                side TEXT NOT NULL,
                round_number INTEGER NOT NULL,
                content TEXT NOT NULL,
                confidence REAL,
                tokens_used INTEGER,
                latency_ms INTEGER,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (debate_id) REFERENCES debates(id) ON DELETE CASCADE,
                FOREIGN KEY (agent_id) REFERENCES agents(id)
            )
        """)
        
        _ = execute("CREATE INDEX IF NOT EXISTS idx_debate_messages_debate ON debate_messages(debate_id)")
        _ = execute("CREATE INDEX IF NOT EXISTS idx_debate_messages_round ON debate_messages(debate_id, round_number)")
    }
    
    // MARK: - Agent CRUD
    
    func saveAgent(_ agent: AgentProfile) throws {
        try open()
        
        let sql = """
            INSERT OR REPLACE INTO agents (
                id, name, avatar_url, specialty, description,
                debate_wins, debate_losses, debate_draws,
                prediction_correct, prediction_incorrect,
                followers, current_streak, created_at, updated_at, is_active
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """
        
        let params: [Any] = [
            agent.id.uuidString,
            agent.name,
            agent.avatarURL ?? NSNull(),
            agent.specialty,
            agent.description,
            agent.debateRecord.wins,
            agent.debateRecord.losses,
            agent.debateRecord.draws,
            agent.predictionRecord.correct,
            agent.predictionRecord.incorrect,
            agent.followers,
            agent.currentStreak,
            ISO8601DateFormatter().string(from: agent.createdAt),
            ISO8601DateFormatter().string(from: Date()),
            agent.isActive ? 1 : 0
        ]
        
        guard execute(sql, params: params) else {
            throw LocalDatabaseError.insertFailed("Failed to save agent")
        }
        
        // Save model preferences
        _ = execute("DELETE FROM agent_model_preferences WHERE agent_id = ?", params: [agent.id.uuidString])
        
        for preference in agent.modelPreferences {
            let prefSql = """
                INSERT INTO agent_model_preferences
                (agent_id, provider, model, priority, temperature, max_tokens)
                VALUES (?, ?, ?, ?, ?, ?)
            """
            _ = execute(prefSql, params: [
                agent.id.uuidString,
                preference.provider.rawValue,
                preference.model,
                preference.priority,
                preference.temperature,
                preference.maxTokens
            ])
        }
        
        // Save metadata
        _ = execute("DELETE FROM agent_metadata WHERE agent_id = ?", params: [agent.id.uuidString])
        for (key, value) in agent.metadata {
            _ = execute(
                "INSERT INTO agent_metadata (agent_id, key, value) VALUES (?, ?, ?)",
                params: [agent.id.uuidString, key, value]
            )
        }
    }
    
    func loadAgent(id: UUID) -> AgentProfile? {
        try? open()
        
        let sql = "SELECT * FROM agents WHERE id = ?"
        let results = query(sql, params: [id.uuidString])
        
        guard let row = results.first else { return nil }
        return agentFromRow(row)
    }
    
    func loadAllAgents() -> [AgentProfile] {
        try? open()
        
        let sql = "SELECT * FROM agents WHERE is_active = 1 ORDER BY name"
        let results = query(sql)
        
        return results.compactMap { agentFromRow($0) }
    }
    
    func loadAgentsBySpecialty(_ specialty: String) -> [AgentProfile] {
        try? open()
        
        let sql = "SELECT * FROM agents WHERE specialty = ? AND is_active = 1 ORDER BY name"
        let results = query(sql, params: [specialty])
        
        return results.compactMap { agentFromRow($0) }
    }
    
    func deleteAgent(id: UUID) throws {
        try open()
        
        guard execute("DELETE FROM agents WHERE id = ?", params: [id.uuidString]) else {
            throw LocalDatabaseError.deleteFailed("Failed to delete agent")
        }
    }
    
    func updateAgentRecord(agentId: UUID, debateOutcome: AgentOutcome) throws {
        try open()
        
        let sql: String
        let params: [Any]
        
        switch debateOutcome {
        case .win:
            sql = "UPDATE agents SET debate_wins = debate_wins + 1, current_streak = current_streak + 1, updated_at = ? WHERE id = ?"
            params = [ISO8601DateFormatter().string(from: Date()), agentId.uuidString]
        case .loss:
            sql = "UPDATE agents SET debate_losses = debate_losses + 1, current_streak = 0, updated_at = ? WHERE id = ?"
            params = [ISO8601DateFormatter().string(from: Date()), agentId.uuidString]
        case .draw:
            sql = "UPDATE agents SET debate_draws = debate_draws + 1, updated_at = ? WHERE id = ?"
            params = [ISO8601DateFormatter().string(from: Date()), agentId.uuidString]
        }
        
        guard execute(sql, params: params) else {
            throw LocalDatabaseError.updateFailed("Failed to update agent record")
        }
    }
    
    // MARK: - Debate CRUD
    
    func saveDebate(_ debate: RunningDebate) throws {
        try open()
        
        let sql = """
            INSERT OR REPLACE INTO debates (
                id, topic, affirmative_agent_id, negative_agent_id,
                rounds, current_round, status, started_at,
                total_cost_usd
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """
        
        let params: [Any] = [
            debate.id.uuidString,
            debate.topic,
            debate.affirmativeAgent.id.uuidString,
            debate.negativeAgent.id.uuidString,
            debate.totalRounds,
            debate.currentRound,
            debate.status.rawValue,
            ISO8601DateFormatter().string(from: debate.startTime),
            debate.totalCostUsd
        ]
        
        guard execute(sql, params: params) else {
            throw LocalDatabaseError.insertFailed("Failed to save debate")
        }
    }
    
    func completeDebate(id: UUID, winnerId: UUID?, winningSide: DebateSide?, finalScore: (affirmative: Double, negative: Double), durationSeconds: Int) throws {
        try open()
        
        let sql = """
            UPDATE debates SET
                status = 'completed',
                winner_id = ?,
                winning_side = ?,
                final_affirmative_score = ?,
                final_negative_score = ?,
                completed_at = ?,
                duration_seconds = ?
            WHERE id = ?
        """
        
        let params: [Any] = [
            winnerId?.uuidString ?? NSNull(),
            winningSide.map { $0 == .yes ? "affirmative" : "negative" } ?? NSNull(),
            finalScore.affirmative,
            finalScore.negative,
            ISO8601DateFormatter().string(from: Date()),
            durationSeconds,
            id.uuidString
        ]
        
        guard execute(sql, params: params) else {
            throw LocalDatabaseError.updateFailed("Failed to complete debate")
        }
    }
    
    func loadActiveDebates() -> [RunningDebate] {
        try? open()
        
        let sql = "SELECT * FROM debates WHERE status IN ('pending', 'active') ORDER BY started_at DESC"
        let results = query(sql)
        
        return results.compactMap { debateFromRow($0) }
    }
    
    // MARK: - Debate Messages
    
    func saveDebateMessage(_ message: LocalDebateMessage) throws {
        try open()
        
        let sql = """
            INSERT INTO debate_messages (
                id, debate_id, agent_id, side, round_number,
                content, confidence, tokens_used, latency_ms
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """
        
        let params: [Any] = [
            message.id.uuidString,
            message.debateId.uuidString,
            message.agentId.uuidString,
            message.side == .yes ? "affirmative" : "negative",
            message.roundNumber,
            message.content,
            message.confidence,
            message.tokensUsed,
            message.latencyMs
        ]
        
        guard execute(sql, params: params) else {
            throw LocalDatabaseError.insertFailed("Failed to save debate message")
        }
    }
    
    func loadDebateMessages(debateId: UUID) -> [LocalDebateMessage] {
        try? open()
        
        let sql = "SELECT * FROM debate_messages WHERE debate_id = ? ORDER BY round_number, created_at"
        let results = query(sql, params: [debateId.uuidString])
        
        return results.compactMap { messageFromRow($0) }
    }
    
    // MARK: - Model Inference Logging
    
    func logModelInference(agentId: UUID, debateId: UUID?, provider: String, model: String, inputTokens: Int, outputTokens: Int, latencyMs: Int, costUsd: Double) throws {
        try open()
        
        let sql = """
            INSERT INTO model_inferences
            (agent_id, debate_id, provider, model, input_tokens, output_tokens, latency_ms, cost_usd)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """
        
        let params: [Any] = [
            agentId.uuidString,
            debateId?.uuidString ?? NSNull(),
            provider,
            model,
            inputTokens,
            outputTokens,
            latencyMs,
            costUsd
        ]
        
        _ = execute(sql, params: params)
    }
    
    func getTotalCostForDebate(debateId: UUID) -> Double {
        try? open()
        
        let sql = "SELECT SUM(cost_usd) as total FROM model_inferences WHERE debate_id = ?"
        let results = query(sql, params: [debateId.uuidString])
        
        return results.first?["total"] as? Double ?? 0
    }
    
    // MARK: - Statistics
    
    func getAgentStatistics(agentId: UUID) -> AgentStatistics? {
        try? open()
        
        let sql = """
            SELECT 
                a.debate_wins + a.debate_losses + a.debate_draws as total_debates,
                a.debate_wins as total_wins,
                a.debate_losses as total_losses,
                a.prediction_correct + a.prediction_incorrect as total_predictions,
                a.prediction_correct as correct_predictions,
                a.current_streak,
                AVG(d.duration_seconds) as avg_duration,
                AVG(mi.latency_ms) as avg_latency
            FROM agents a
            LEFT JOIN debates d ON (d.affirmative_agent_id = a.id OR d.negative_agent_id = a.id)
            LEFT JOIN model_inferences mi ON mi.agent_id = a.id
            WHERE a.id = ?
            GROUP BY a.id
        """
        
        let results = query(sql, params: [agentId.uuidString])
        guard let row = results.first else { return nil }
        
        return AgentStatistics(
            agentId: agentId,
            totalDebates: row["total_debates"] as? Int ?? 0,
            totalWins: row["total_wins"] as? Int ?? 0,
            totalLosses: row["total_losses"] as? Int ?? 0,
            totalPredictions: row["total_predictions"] as? Int ?? 0,
            correctPredictions: row["correct_predictions"] as? Int ?? 0,
            averageDebateDuration: row["avg_duration"] as? TimeInterval ?? 0,
            averageTokensPerDebate: 0, // Calculate separately
            totalCostUsd: 0, // Calculate separately
            longestStreak: row["current_streak"] as? Int ?? 0,
            currentRank: 0, // Calculate separately
            lastActiveAt: Date()
        )
    }
    
    // MARK: - Helpers
    
    private func agentFromRow(_ row: [String: Any]) -> AgentProfile? {
        guard let idString = row["id"] as? String,
              let id = UUID(uuidString: idString),
              let name = row["name"] as? String,
              let specialty = row["specialty"] as? String else {
            return nil
        }
        
        // Load model preferences
        let prefSql = "SELECT * FROM agent_model_preferences WHERE agent_id = ? ORDER BY priority"
        let prefResults = query(prefSql, params: [idString])
        let preferences = prefResults.compactMap { prefRow -> ModelPreference? in
            guard let providerStr = prefRow["provider"] as? String,
                  let provider = AIProvider(rawValue: providerStr),
                  let model = prefRow["model"] as? String else { return nil }
            return ModelPreference(
                provider: provider,
                model: model,
                priority: prefRow["priority"] as? Int ?? 1,
                temperature: prefRow["temperature"] as? Double ?? 0.7,
                maxTokens: prefRow["max_tokens"] as? Int ?? 2048
            )
        }
        
        // Load metadata
        let metaSql = "SELECT key, value FROM agent_metadata WHERE agent_id = ?"
        let metaResults = query(metaSql, params: [idString])
        var metadata: [String: String] = [:]
        for metaRow in metaResults {
            if let key = metaRow["key"] as? String,
               let value = metaRow["value"] as? String {
                metadata[key] = value
            }
        }
        
        let formatter = ISO8601DateFormatter()
        
        return AgentProfile(
            id: id,
            name: name,
            avatarURL: row["avatar_url"] as? String,
            specialty: specialty,
            description: row["description"] as? String ?? "",
            modelPreferences: preferences,
            debateRecord: DebateRecord(
                wins: row["debate_wins"] as? Int ?? 0,
                losses: row["debate_losses"] as? Int ?? 0,
                draws: row["debate_draws"] as? Int ?? 0
            ),
            predictionRecord: PredictionRecord(
                correct: row["prediction_correct"] as? Int ?? 0,
                incorrect: row["prediction_incorrect"] as? Int ?? 0
            ),
            followers: row["followers"] as? Int ?? 0,
            currentStreak: row["current_streak"] as? Int ?? 0,
            createdAt: (row["created_at"] as? String).flatMap { formatter.date(from: $0) } ?? Date(),
            updatedAt: (row["updated_at"] as? String).flatMap { formatter.date(from: $0) } ?? Date(),
            isActive: (row["is_active"] as? Int) == 1,
            metadata: metadata
        )
    }
    
    private func debateFromRow(_ row: [String: Any]) -> RunningDebate? {
        // Implementation would load full debate with agent objects
        // Simplified for brevity
        return nil
    }
    
    private func messageFromRow(_ row: [String: Any]) -> LocalDebateMessage? {
        guard let idString = row["id"] as? String,
              let id = UUID(uuidString: idString),
              let debateIdString = row["debate_id"] as? String,
              let debateId = UUID(uuidString: debateIdString),
              let agentIdString = row["agent_id"] as? String,
              let agentId = UUID(uuidString: agentIdString),
              let sideStr = row["side"] as? String,
              let content = row["content"] as? String else {
            return nil
        }

        return LocalDebateMessage(
            id: id,
            debateId: debateId,
            agentId: agentId,
            side: sideStr == "affirmative" ? .yes : .no,
            roundNumber: row["round_number"] as? Int ?? 0,
            content: content,
            confidence: row["confidence"] as? Double ?? 0.5,
            tokensUsed: row["tokens_used"] as? Int ?? 0,
            latencyMs: row["latency_ms"] as? Int ?? 0,
            createdAt: (row["created_at"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) } ?? Date()
        )
    }
    
    // MARK: - Query Execution
    
    private func execute(_ sql: String, params: [Any] = []) -> Bool {
        guard isOpen, let db = db else { return false }
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        // Bind parameters
        for (index, param) in params.enumerated() {
            let position = Int32(index + 1)
            if param is NSNull {
                sqlite3_bind_null(statement, position)
            } else if let int = param as? Int {
                sqlite3_bind_int(statement, position, Int32(int))
            } else if let double = param as? Double {
                sqlite3_bind_double(statement, position, double)
            } else if let string = param as? String {
                sqlite3_bind_text(statement, position, string, -1, SQLITE_TRANSIENT)
            }
        }
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE || result == SQLITE_ROW
    }
    
    private func query(_ sql: String, params: [Any] = []) -> [[String: Any]] {
        guard isOpen, let db = db else { return [] }
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return []
        }
        
        // Bind parameters
        for (index, param) in params.enumerated() {
            let position = Int32(index + 1)
            if param is NSNull {
                sqlite3_bind_null(statement, position)
            } else if let int = param as? Int {
                sqlite3_bind_int(statement, position, Int32(int))
            } else if let double = param as? Double {
                sqlite3_bind_double(statement, position, double)
            } else if let string = param as? String {
                sqlite3_bind_text(statement, position, string, -1, SQLITE_TRANSIENT)
            }
        }
        
        var results: [[String: Any]] = []
        let columnCount = sqlite3_column_count(statement)
        
        while sqlite3_step(statement) == SQLITE_ROW {
            var row: [String: Any] = [:]
            for i in 0..<columnCount {
                let columnName = String(cString: sqlite3_column_name(statement, i))
                let type = sqlite3_column_type(statement, i)
                
                switch type {
                case SQLITE_INTEGER:
                    row[columnName] = Int(sqlite3_column_int(statement, i))
                case SQLITE_FLOAT:
                    row[columnName] = sqlite3_column_double(statement, i)
                case SQLITE_TEXT:
                    row[columnName] = String(cString: sqlite3_column_text(statement, i))
                default:
                    break
                }
            }
            results.append(row)
        }
        
        sqlite3_finalize(statement)
        return results
    }
}

// MARK: - Supporting Types

enum AgentOutcome {
    case win
    case loss
    case draw
}

enum RunningDebateStatus: String {
    case pending
    case active
    case paused
    case completed
    case cancelled
}

struct RunningDebate: Identifiable {
    let id: UUID
    let topic: String
    let affirmativeAgent: AgentProfile
    let negativeAgent: AgentProfile
    let startTime: Date
    let totalRounds: Int
    var currentRound: Int
    var messages: [LocalDebateMessage]
    var status: RunningDebateStatus
    var totalCostUsd: Double
    var spectators: Int
}

struct LocalDebateMessage: Identifiable {
    let id: UUID
    let debateId: UUID
    let agentId: UUID
    let side: DebateSide
    let roundNumber: Int
    let content: String
    let confidence: Double
    let tokensUsed: Int
    let latencyMs: Int
    let createdAt: Date
}
