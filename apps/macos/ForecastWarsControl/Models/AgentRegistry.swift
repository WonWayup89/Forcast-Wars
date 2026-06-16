import Foundation
import Combine
import SwiftUI

// MARK: - Agent Registry

@MainActor
class AgentRegistry: ObservableObject {
    static let shared = AgentRegistry()
    
    @Published var agents: [AgentProfile] = []
    @Published var isLoading = false
    @Published var lastError: Error?
    
    private let database: LocalDatabase
    private let eventBus: EventBus
    private var cancellables = Set<AnyCancellable>()
    
    private init(database: LocalDatabase = .shared, eventBus: EventBus = .shared) {
        self.database = database
        self.eventBus = eventBus
        
        // Load agents on initialization
        Task {
            await loadAgents()
        }
    }
    
    // MARK: - Load Agents
    
    func loadAgents() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try database.open()
            let loadedAgents = database.loadAllAgents()
            
            // If no agents exist, seed with defaults
            if loadedAgents.isEmpty {
                await seedDefaultAgents()
            } else {
                agents = loadedAgents
            }
        } catch {
            lastError = error
            // Fall back to default agents in memory
            agents = AgentProfile.defaultAgents
        }
    }
    
    private func seedDefaultAgents() async {
        for agent in AgentProfile.defaultAgents {
            do {
                try database.saveAgent(agent)
            } catch {
                print("Failed to seed agent \(agent.name): \(error)")
            }
        }
        
        agents = AgentProfile.defaultAgents
        
        // Publish events for each created agent
        for agent in agents {
            eventBus.publish(.agentCreated(AgentCreatedEvent(
                agentId: agent.id,
                name: agent.name,
                specialty: agent.specialty,
                timestamp: Date()
            )))
        }
    }
    
    // MARK: - Get Agents
    
    func getAgent(id: UUID) -> AgentProfile? {
        agents.first { $0.id == id }
    }
    
    func getAgent(name: String) -> AgentProfile? {
        agents.first { $0.name.lowercased() == name.lowercased() }
    }
    
    func getAgents(bySpecialty specialty: String) -> [AgentProfile] {
        agents.filter { $0.specialty.lowercased() == specialty.lowercased() }
    }
    
    func getTopAgents(limit: Int = 10) -> [AgentProfile] {
        agents
            .sorted { $0.debateWinRate > $1.debateWinRate }
            .prefix(limit)
            .map { $0 }
    }
    
    func getAgentByStreak(minimumStreak: Int = 5) -> [AgentProfile] {
        agents.filter { $0.currentStreak >= minimumStreak }
    }
    
    var totalAgents: Int {
        agents.count
    }
    
    var activeAgents: Int {
        agents.filter { $0.isActive }.count
    }
    
    // MARK: - Create Agent
    
    func createAgent(
        name: String,
        specialty: String,
        description: String = "",
        modelPreferences: [ModelPreference] = [ModelPreference(provider: .ollama, model: "llama3.2")],
        avatarURL: String? = nil
    ) async throws -> AgentProfile {
        
        // Validate name is unique
        guard getAgent(name: name) == nil else {
            throw AgentRegistryError.duplicateName
        }
        
        let agent = AgentProfile(
            name: name,
            avatarURL: avatarURL,
            specialty: specialty,
            description: description,
            modelPreferences: modelPreferences,
            debateRecord: DebateRecord(),
            predictionRecord: PredictionRecord(),
            followers: 0,
            currentStreak: 0
        )
        
        // Save to database
        try database.saveAgent(agent)
        
        // Add to in-memory list
        agents.append(agent)
        
        // Publish event
        eventBus.publish(.agentCreated(AgentCreatedEvent(
            agentId: agent.id,
            name: agent.name,
            specialty: agent.specialty,
            timestamp: Date()
        )))
        
        return agent
    }
    
    // MARK: - Update Agent
    
    func updateAgent(id: UUID, updates: (inout AgentProfile) -> Void) async throws {
        guard let index = agents.firstIndex(where: { $0.id == id }) else {
            throw AgentRegistryError.agentNotFound
        }
        
        var agent = agents[index]
        updates(&agent)
        agent.updatedAt = Date()
        
        // Save to database
        try database.saveAgent(agent)
        
        // Update in-memory
        agents[index] = agent
        
        // Publish event
        eventBus.publish(.agentUpdated(AgentUpdatedEvent(
            agentId: agent.id,
            changes: [:], // Could include actual changed fields
            timestamp: Date()
        )))
    }
    
    func updateAgentModelPreferences(id: UUID, preferences: [ModelPreference]) async throws {
        try await updateAgent(id: id) { agent in
            agent.modelPreferences = preferences.sorted { $0.priority < $1.priority }
        }
    }
    
    func updateAgentDescription(id: UUID, description: String) async throws {
        try await updateAgent(id: id) { agent in
            agent.description = description
        }
    }
    
    func updateAgentAvatar(id: UUID, avatarURL: String) async throws {
        try await updateAgent(id: id) { agent in
            agent.avatarURL = avatarURL
        }
    }
    
    // MARK: - Record Debate Outcome
    
    func recordDebateOutcome(agentId: UUID, outcome: AgentOutcome) async throws {
        // Update database record
        try database.updateAgentRecord(agentId: agentId, debateOutcome: outcome)
        
        // Update in-memory agent
        if let index = agents.firstIndex(where: { $0.id == agentId }) {
            var agent = agents[index]
            
            switch outcome {
            case .win:
                agent.debateRecord.addWin()
                agent.currentStreak += 1
            case .loss:
                agent.debateRecord.addLoss()
                agent.currentStreak = 0
            case .draw:
                agent.debateRecord.addDraw()
            }
            
            agent.updatedAt = Date()
            agents[index] = agent
        }
        
        // Publish event
        eventBus.publish(.agentAction(AgentActionEvent(
            agentId: agentId,
            action: "debate_\(outcome)",
            details: ["outcome": String(describing: outcome)],
            timestamp: Date()
        )))
    }
    
    func recordPredictionOutcome(agentId: UUID, correct: Bool) async throws {
        try await updateAgent(id: agentId) { agent in
            if correct {
                agent.predictionRecord.addCorrect()
            } else {
                agent.predictionRecord.addIncorrect()
            }
        }
    }
    
    // MARK: - Followers
    
    func addFollowers(agentId: UUID, count: Int = 1) async throws {
        try await updateAgent(id: agentId) { agent in
            agent.followers += count
        }
    }
    
    // MARK: - Delete Agent
    
    func deleteAgent(id: UUID) async throws {
        // Remove from database
        try database.deleteAgent(id: id)
        
        // Remove from in-memory list
        agents.removeAll { $0.id == id }
    }
    
    func deactivateAgent(id: UUID) async throws {
        try await updateAgent(id: id) { agent in
            agent.isActive = false
        }
    }
    
    func reactivateAgent(id: UUID) async throws {
        try await updateAgent(id: id) { agent in
            agent.isActive = true
        }
    }
    
    // MARK: - Statistics
    
    func getStatistics(agentId: UUID) -> AgentStatistics? {
        database.getAgentStatistics(agentId: agentId)
    }
    
    func getGlobalStatistics() -> GlobalStatistics {
        let totalDebates = agents.reduce(0) { $0 + $1.totalDebates }
        let totalPredictions = agents.reduce(0) { $0 + $1.totalPredictions }
        let avgAccuracy = agents.map { $0.accuracy }.reduce(0, +) / Double(max(agents.count, 1))
        
        return GlobalStatistics(
            totalAgents: agents.count,
            totalDebates: totalDebates,
            totalPredictions: totalPredictions,
            averageAccuracy: avgAccuracy,
            topAgent: agents.max { $0.debateWinRate < $1.debateWinRate }
        )
    }
    
    // MARK: - Model Selection
    
    func getPreferredModel(for agentId: UUID, requiresHighQuality: Bool = false) -> ModelPreference? {
        guard let agent = getAgent(id: agentId) else { return nil }
        
        let preferences = agent.modelPreferences
            .filter { $0.provider != .appleFoundation || requiresHighQuality }
            .sorted { $0.priority < $1.priority }
        
        // Return first available provider
        return preferences.first
    }
    
    func getAllAvailableModels(for agentId: UUID) -> [ModelPreference] {
        guard let agent = getAgent(id: agentId) else { return [] }
        return agent.modelPreferences.sorted { $0.priority < $1.priority }
    }
    
    // MARK: - Import/Export
    
    func exportAgent(agentId: UUID) -> Data? {
        guard let agent = getAgent(id: agentId) else { return nil }
        return try? JSONEncoder().encode(agent)
    }
    
    func importAgent(data: Data) throws -> AgentProfile {
        let agent = try JSONDecoder().decode(AgentProfile.self, from: data)
        
        // Generate new ID to avoid conflicts
        var newAgent = agent
        newAgent.id = UUID()
        newAgent.createdAt = Date()
        newAgent.updatedAt = Date()
        newAgent.debateRecord = DebateRecord()
        newAgent.predictionRecord = PredictionRecord()
        newAgent.followers = 0
        newAgent.currentStreak = 0
        
        try database.saveAgent(newAgent)
        agents.append(newAgent)
        
        eventBus.publish(.agentCreated(AgentCreatedEvent(
            agentId: newAgent.id,
            name: newAgent.name,
            specialty: newAgent.specialty,
            timestamp: Date()
        )))
        
        return newAgent
    }
    
    // MARK: - Specialty Management
    
    var allSpecialties: [String] {
        Array(Set(agents.map { $0.specialty })).sorted()
    }
    
    func getAgentsGroupedBySpecialty() -> [String: [AgentProfile]] {
        Dictionary(grouping: agents) { $0.specialty }
    }
}

// MARK: - Errors

enum AgentRegistryError: Error, LocalizedError {
    case agentNotFound
    case duplicateName
    case databaseError(Error)
    case invalidData
    
    var errorDescription: String? {
        switch self {
        case .agentNotFound:
            return "Agent not found in registry"
        case .duplicateName:
            return "An agent with this name already exists"
        case .databaseError(let error):
            return "Database error: \(error.localizedDescription)"
        case .invalidData:
            return "Invalid agent data"
        }
    }
}

// MARK: - Statistics

struct GlobalStatistics {
    let totalAgents: Int
    let totalDebates: Int
    let totalPredictions: Int
    let averageAccuracy: Double
    let topAgent: AgentProfile?
}
