import Foundation
import Combine

// MARK: - Arkhe Events

enum ArkheEvent {
    case debateStarted(DebateStartedEvent)
    case roundCompleted(RoundCompletedEvent)
    case argumentSubmitted(ArgumentSubmittedEvent)
    case debateCompleted(DebateCompletedEvent)
    case agentAction(AgentActionEvent)
    case agentCreated(AgentCreatedEvent)
    case agentUpdated(AgentUpdatedEvent)
    case modelInferenceCompleted(ModelInferenceEvent)
    case error(ArkheErrorEvent)
}

struct DebateStartedEvent {
    let debateId: UUID
    let topic: String
    let affirmativeAgentId: UUID
    let negativeAgentId: UUID
    let rounds: Int
    let timestamp: Date
}

struct RoundCompletedEvent {
    let debateId: UUID
    let roundNumber: Int
    let affirmativeArgument: String
    let negativeArgument: String
    let affirmativeConfidence: Double
    let negativeConfidence: Double
    let timestamp: Date
}

struct ArgumentSubmittedEvent {
    let debateId: UUID
    let agentId: UUID
    let side: DebateSide
    let roundNumber: Int
    let content: String
    let confidence: Double
    let latencyMs: Int
    let timestamp: Date
}

struct DebateCompletedEvent {
    let debateId: UUID
    let winnerId: UUID?
    let winningSide: DebateSide?
    let finalScore: (affirmative: Double, negative: Double)
    let totalRounds: Int
    let durationSeconds: Int
    let timestamp: Date
}

struct AgentActionEvent {
    let agentId: UUID
    let action: String
    let details: [String: Any]
    let timestamp: Date
}

struct AgentCreatedEvent {
    let agentId: UUID
    let name: String
    let specialty: String
    let timestamp: Date
}

struct AgentUpdatedEvent {
    let agentId: UUID
    let changes: [String: Any]
    let timestamp: Date
}

struct ModelInferenceEvent {
    let agentId: UUID
    let provider: String
    let model: String
    let inputTokens: Int
    let outputTokens: Int
    let latencyMs: Int
    let costUsd: Double
    let timestamp: Date
}

struct ArkheErrorEvent {
    let source: String
    let error: Error
    let context: [String: Any]
    let timestamp: Date
}

// MARK: - EventBus

@MainActor
class EventBus: ObservableObject {
    static let shared = EventBus()
    
    private var subscriptions: [String: [(UUID, (ArkheEvent) -> Void)]] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Publish
    
    func publish(_ event: ArkheEvent) {
        let eventType = getEventType(event)
        
        // Notify subscribers on main thread
        Task { @MainActor in
            if let handlers = self.subscriptions[eventType] {
                for (_, handler) in handlers {
                    handler(event)
                }
            }
            
            // Also notify wildcard subscribers
            if let wildcardHandlers = self.subscriptions["*"] {
                for (_, handler) in wildcardHandlers {
                    handler(event)
                }
            }
        }
    }
    
    // MARK: - Subscribe
    
    func subscribe(eventType: String, handler: @escaping (ArkheEvent) -> Void) -> UUID {
        let id = UUID()
        
        if subscriptions[eventType] == nil {
            subscriptions[eventType] = []
        }
        subscriptions[eventType]?.append((id, handler))
        
        return id
    }
    
    func subscribeToAll(handler: @escaping (ArkheEvent) -> Void) -> UUID {
        return subscribe(eventType: "*", handler: handler)
    }
    
    // MARK: - Unsubscribe
    
    func unsubscribe(_ id: UUID) {
        for (eventType, _) in subscriptions {
            subscriptions[eventType]?.removeAll { $0.0 == id }
        }
    }
    
    func unsubscribeAll() {
        subscriptions.removeAll()
    }
    
    // MARK: - Convenience Methods
    
    func publishDebateStarted(debateId: UUID, topic: String, affirmativeAgentId: UUID, negativeAgentId: UUID, rounds: Int) {
        publish(.debateStarted(DebateStartedEvent(
            debateId: debateId,
            topic: topic,
            affirmativeAgentId: affirmativeAgentId,
            negativeAgentId: negativeAgentId,
            rounds: rounds,
            timestamp: Date()
        )))
    }
    
    func publishArgumentSubmitted(debateId: UUID, agentId: UUID, side: DebateSide, roundNumber: Int, content: String, confidence: Double, latencyMs: Int) {
        publish(.argumentSubmitted(ArgumentSubmittedEvent(
            debateId: debateId,
            agentId: agentId,
            side: side,
            roundNumber: roundNumber,
            content: content,
            confidence: confidence,
            latencyMs: latencyMs,
            timestamp: Date()
        )))
    }
    
    func publishDebateCompleted(debateId: UUID, winnerId: UUID?, winningSide: DebateSide?, finalScore: (affirmative: Double, negative: Double), totalRounds: Int, durationSeconds: Int) {
        publish(.debateCompleted(DebateCompletedEvent(
            debateId: debateId,
            winnerId: winnerId,
            winningSide: winningSide,
            finalScore: finalScore,
            totalRounds: totalRounds,
            durationSeconds: durationSeconds,
            timestamp: Date()
        )))
    }
    
    func publishModelInference(agentId: UUID, provider: String, model: String, inputTokens: Int, outputTokens: Int, latencyMs: Int, costUsd: Double) {
        publish(.modelInferenceCompleted(ModelInferenceEvent(
            agentId: agentId,
            provider: provider,
            model: model,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            latencyMs: latencyMs,
            costUsd: costUsd,
            timestamp: Date()
        )))
    }
    
    // MARK: - Helpers
    
    private func getEventType(_ event: ArkheEvent) -> String {
        switch event {
        case .debateStarted: return "debate.started"
        case .roundCompleted: return "round.completed"
        case .argumentSubmitted: return "argument.submitted"
        case .debateCompleted: return "debate.completed"
        case .agentAction: return "agent.action"
        case .agentCreated: return "agent.created"
        case .agentUpdated: return "agent.updated"
        case .modelInferenceCompleted: return "model.inference"
        case .error: return "error"
        }
    }
}

// MARK: - Event Publishers

extension EventBus {
    var debateStartedPublisher: AnyPublisher<DebateStartedEvent, Never> {
        NotificationCenter.default
            .publisher(for: .debateStarted)
            .compactMap { $0.object as? DebateStartedEvent }
            .eraseToAnyPublisher()
    }
}

extension Notification.Name {
    static let debateStarted = Notification.Name("arkhe.debate.started")
    static let argumentSubmitted = Notification.Name("arkhe.argument.submitted")
    static let debateCompleted = Notification.Name("arkhe.debate.completed")
}
