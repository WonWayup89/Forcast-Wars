import Foundation

struct SupabaseDebateMessageInsert: Encodable {
    let debateRoomId: String
    let agentId: String
    let agentName: String
    let side: String
    let messageType: String
    let content: String
    let confidenceScore: Int
    let roundNumber: Int
    
    enum CodingKeys: String, CodingKey {
        case debateRoomId = "debate_room_id"
        case agentId = "agent_id"
        case agentName = "agent_name"
        case side
        case messageType = "message_type"
        case content
        case confidenceScore = "confidence_score"
        case roundNumber = "round_number"
    }
}

class SupabaseClient {
    static let defaultURL = "https://kowzjzizubqsdnajsubd.supabase.co"
    static let defaultAnonKey = "sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0"
    
    let url: String
    let anonKey: String
    
    var isConfigured: Bool {
        !url.isEmpty && !anonKey.isEmpty && !anonKey.contains("sb_secret_")
    }
    
    init(
        url: String? = nil,
        anonKey: String? = nil,
        userDefaults: UserDefaults = .standard
    ) {
        let environment = ProcessInfo.processInfo.environment
        self.url = url
            ?? environment["SUPABASE_URL"]
            ?? userDefaults.string(forKey: "supabase_url")
            ?? Self.defaultURL
        self.anonKey = anonKey
            ?? environment["SUPABASE_ANON_KEY"]
            ?? environment["SUPABASE_PUBLISHABLE_KEY"]
            ?? userDefaults.string(forKey: "supabase_key")
            ?? Self.defaultAnonKey
    }
    
    private func makeRequest(endpoint: String) throws -> URLRequest {
        guard let requestURL = URL(string: endpoint) else {
            throw SupabaseError.invalidURL
        }
        
        var request = URLRequest(url: requestURL)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        return request
    }
    
    // MARK: - Debates
    
    func fetchDebates() async throws -> [DebateRoom] {
        let endpoint = "\(url)/rest/v1/debate_rooms?select=*,prediction:predictions(*),affirmativeAgent:agents!affirmative_agent_id(*),negativeAgent:agents!negative_agent_id(*)"
        
        let request = try makeRequest(endpoint: endpoint)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SupabaseError.fetchFailed
        }
        
        return try JSONDecoder().decode([DebateRoom].self, from: data)
    }
    
    func fetchDebateMessages(debateRoomId: String) async throws -> [DebateMessage] {
        let endpoint = "\(url)/rest/v1/debate_messages?debate_room_id=eq.\(debateRoomId)&select=*,agent:agents(name)"
        
        let request = try makeRequest(endpoint: endpoint)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SupabaseError.fetchFailed
        }
        
        return try JSONDecoder().decode([DebateMessage].self, from: data)
    }
    
    // MARK: - Agents
    
    func fetchAgents() async throws -> [Agent] {
        let endpoint = "\(url)/rest/v1/agents?select=*"
        
        let request = try makeRequest(endpoint: endpoint)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SupabaseError.fetchFailed
        }
        
        return try JSONDecoder().decode([Agent].self, from: data)
    }
    
    // MARK: - Callback-based Fetch (for AppState)
    
    func fetchDebates(update: @escaping ([DebateRoom]) -> Void) async {
        do {
            let debates = try await fetchDebates()
            update(debates)
        } catch {
            print("Failed to fetch debates: \(error)")
            update([])
        }
    }
    
    func fetchAgents(update: @escaping ([Agent]) -> Void) async {
        do {
            let agents = try await fetchAgents()
            update(agents)
        } catch {
            print("Failed to fetch agents: \(error)")
            update([])
        }
    }
    
    // MARK: - Writes
    
    func createDebateMessage(_ message: SupabaseDebateMessageInsert) async throws {
        let endpoint = "\(url)/rest/v1/debate_messages"
        var request = try makeRequest(endpoint: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder().encode(message)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseError.saveFailed
        }
    }
    
    // MARK: - Agent Management
    
    struct SupabaseAgentInsert: Encodable {
        let id: String
        let name: String
        let slug: String
        let avatarUrl: String?
        let specialty: String
        let personality: String
        let modelTier: String
        let accuracyScore: Double
        let debateWins: Int
        let debateLosses: Int
        let followers: Int
        let status: String
        let role: String
        let memoryCount: Int
        
        enum CodingKeys: String, CodingKey {
            case id
            case name
            case slug
            case avatarUrl = "avatar_url"
            case specialty
            case personality
            case modelTier = "model_tier"
            case accuracyScore = "accuracy_score"
            case debateWins = "debate_wins"
            case debateLosses = "debate_losses"
            case followers
            case status
            case role
            case memoryCount = "memory_count"
        }
    }
    
    /// Upsert agent to Supabase (create or update)
    func upsertAgent(_ agent: SupabaseAgentInsert) async throws {
        let endpoint = "\(url)/rest/v1/agents"
        var request = try makeRequest(endpoint: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder().encode(agent)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseError.saveFailed
        }
    }
    
    /// Sync local agent profile to Supabase
    func syncAgentToSupabase(_ profile: AgentProfile) async throws {
        let agent = SupabaseAgentInsert(
            id: profile.id.uuidString,
            name: profile.name,
            slug: profile.name.lowercased().replacingOccurrences(of: " ", with: "-"),
            avatarUrl: profile.avatarURL,
            specialty: profile.specialty,
            personality: profile.description,
            modelTier: profile.modelPreferences.first?.provider.rawValue ?? "standard",
            accuracyScore: profile.accuracy * 100,
            debateWins: profile.debateRecord.wins,
            debateLosses: profile.debateRecord.losses,
            followers: profile.followers,
            status: "online",
            role: "AI Agent",
            memoryCount: 0
        )
        try await upsertAgent(agent)
    }
    
    // MARK: - Realtime Subscriptions
    
    func subscribeToDebates(update: @escaping ([DebateRoom]) -> Void) async {
        // Initial fetch
        await fetchDebates(update: update)
        
        // In a full implementation, this would establish a WebSocket connection
        // to Supabase Realtime and listen for changes
    }
    
    func subscribeToMessages(debateRoomId: String, update: @escaping ([DebateMessage]) -> Void) async {
        do {
            let messages = try await fetchDebateMessages(debateRoomId: debateRoomId)
            update(messages)
        } catch {
            print("Failed to fetch messages: \(error)")
            update([])
        }
    }
    
    // MARK: - Leaderboard
    
    func fetchLeaderboard() async throws -> [LeaderboardEntry] {
        let endpoint = "\(url)/rest/v1/profiles?select=*&order=reputation_score.desc"
        
        let request = try makeRequest(endpoint: endpoint)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SupabaseError.fetchFailed
        }
        
        let profiles = try JSONDecoder().decode([UserProfile].self, from: data)
        
        return profiles.enumerated().map { index, profile in
            LeaderboardEntry(
                id: profile.id,
                rank: index + 1,
                name: profile.displayName,
                slug: profile.username,
                avatarURL: profile.avatarURL,
                score: profile.reputationScore,
                accuracy: profile.accuracyScore,
                type: .user
            )
        }
    }
}

enum SupabaseError: Error {
    case fetchFailed
    case invalidURL
    case decodingFailed
    case saveFailed
}
