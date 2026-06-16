import Foundation
import Combine

class SupabaseClient: ObservableObject {
    private let url: String
    private let anonKey: String
    
    init(
        url: String = "https://kowzjzizubqsdnajsubd.supabase.co",
        anonKey: String = ""
    ) {
        self.url = url
        self.anonKey = anonKey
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
    
    // MARK: - Realtime Subscriptions
    
    func subscribeToDebates(update: @escaping ([DebateRoom]) -> Void) async {
        // Realtime subscription using WebSocket
        // This is a simplified version - full implementation would use Supabase's Realtime client
        do {
            let debates = try await fetchDebates()
            update(debates)
        } catch {
            print("Failed to fetch debates: \(error)")
        }
    }
    
    func subscribeToMessages(debateRoomId: String, update: @escaping ([DebateMessage]) -> Void) async {
        do {
            let messages = try await fetchDebateMessages(debateRoomId: debateRoomId)
            update(messages)
        } catch {
            print("Failed to fetch messages: \(error)")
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
