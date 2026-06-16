import Foundation

protocol DebateRunnerDelegate: AnyObject {
    func debateRunner(_ runner: DebateRunner, didStartDebate debateId: String, predictionId: String)
    func debateRunner(_ runner: DebateRunner, didGenerateMessage message: DebateMessage)
    func debateRunner(_ runner: DebateRunner, didCompleteDebate debateId: String)
    func debateRunner(_ runner: DebateRunner, didEncounterError error: Error)
}

struct DebateRunnerInput {
    let debateRoomId: String
    let predictionId: String
    let title: String
    let yesPosition: String
    let noPosition: String
    let affirmativeAgentId: String
    let negativeAgentId: String
    let affirmativeName: String
    let negativeName: String
}

class DebateRunner {
    weak var delegate: DebateRunnerDelegate?
    
    private let orchestrator: DebateOrchestrator
    private let supabaseClient: SupabaseClient?
    
    init(
        orchestrator: DebateOrchestrator,
        supabaseClient: SupabaseClient? = nil
    ) {
        self.orchestrator = orchestrator
        self.supabaseClient = supabaseClient
    }
    
    // MARK: - Public API
    
    func runDebate(input: DebateRunnerInput) async {
        do {
            // Start the debate
            let debateId = try await orchestrator.startDebate(
                predictionId: input.predictionId,
                predictionSlug: input.debateRoomId,
                title: input.title,
                description: "\(input.yesPosition) vs \(input.noPosition)",
                yesPosition: input.yesPosition,
                noPosition: input.noPosition,
                affirmativeAgentId: input.affirmativeAgentId,
                negativeAgentId: input.negativeAgentId,
                debateRoomId: input.debateRoomId
            )
            
            await MainActor.run {
                delegate?.debateRunner(self, didStartDebate: debateId, predictionId: input.predictionId)
            }
            
            // Monitor debate progress
            await monitorDebate(debateId: debateId)
            
        } catch {
            await MainActor.run {
                delegate?.debateRunner(self, didEncounterError: error)
            }
        }
    }
    
    func triggerAgentTurn(debateId: String, agentId: String, side: DebateSide) async {
        do {
            try await orchestrator.triggerAgentTurn(debateId: debateId, agentId: agentId, side: side)
        } catch {
            await MainActor.run {
                delegate?.debateRunner(self, didEncounterError: error)
            }
        }
    }
    
    func pauseDebate(debateId: String) {
        orchestrator.pauseDebate(debateId: debateId)
    }
    
    func resumeDebate(debateId: String) async {
        do {
            try await orchestrator.resumeDebate(debateId: debateId)
        } catch {
            await MainActor.run {
                delegate?.debateRunner(self, didEncounterError: error)
            }
        }
    }
    
    // MARK: - Private
    
    private func monitorDebate(debateId: String) async {
        // Subscribe to Supabase realtime updates for this debate
        guard let client = supabaseClient else { return }
        
        await client.subscribeToMessages(debateRoomId: debateId) { [weak self] messages in
            guard let self = self else { return }
            
            Task { @MainActor in
                for message in messages {
                    self.delegate?.debateRunner(self, didGenerateMessage: message)
                }
            }
        }
    }
}
