import Foundation
import Combine

class SupabaseClient: ObservableObject {
    private let url: String
    private let anonKey: String
    
    var isConfigured: Bool {
        !anonKey.isEmpty && anonKey != ""
    }
    
    init(
        url: String = "https://kowzjzizubqsdnajsubd.supabase.co",
        anonKey: String? = nil
    ) {
        self.url = url
        // Try to load from environment or use provided key
        self.anonKey = anonKey ?? ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"] ?? ""
    }
    
    // MARK: - Debates
    
    func fetchDebates() async throws -> [DebateRoom] {
        let endpoint = "\(url)/rest/v1/debate_rooms?select=*,prediction:predictions(*),affirmativeAgent:agents!affirmative_agent_id(*),negativeAgent:agents!negative_agent_id(*)"
        
        var request = URLRequest(url: URL(string: endpoint)!)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SupabaseError.fetchFailed
        }
        
        return try JSONDecoder().decode([DebateRoom].self, from: data)
    }
    
    func fetchDebateMessages(debateRoomId: String) async throws -> [DebateMessage] {
        let endpoint = "\(url)/rest/v1/debate_messages?debate_room_id=eq.\(debateRoomId)&select=*,agent:agents(name)"
        
        var request = URLRequest(url: URL(string: endpoint)!)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        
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
        
        var request = URLRequest(url: URL(string: endpoint)!)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        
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
        
        var request = URLRequest(url: URL(string: endpoint)!)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        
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
}
