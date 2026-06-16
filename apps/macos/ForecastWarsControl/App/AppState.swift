import SwiftUI
import Combine

class AppState: ObservableObject {
    @Published var isConnectedToHermes = false
    @Published var activeDebates: [DebateRoom] = []
    @Published var agents: [Agent] = []
    @Published var recentMessages: [DebateMessage] = []
    @Published var connectionStatus: ConnectionStatus = .disconnected
    
    private var cancellables = Set<AnyCancellable>()
    private let hermesClient: HermesClient
    private let supabaseClient: SupabaseClient
    
    init() {
        self.hermesClient = HermesClient()
        self.supabaseClient = SupabaseClient()
        
        setupConnections()
    }
    
    private func setupConnections() {
        hermesClient.$isConnected
            .assign(to: &$isConnectedToHermes)
        
        hermesClient.$connectionStatus
            .assign(to: &$connectionStatus)
        
        Task {
            await hermesClient.connect()
            await supabaseClient.subscribeToDebates { [weak self] debates in
                DispatchQueue.main.async {
                    self?.activeDebates = debates
                }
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
