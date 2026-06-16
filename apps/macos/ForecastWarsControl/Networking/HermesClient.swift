import Foundation
import Combine
import SwiftUI

enum ConnectionStatus: String {
    case connected = "Connected"
    case connecting = "Connecting..."
    case disconnected = "Disconnected"
    case error = "Error"
    
    var color: Color {
        switch self {
        case .connected: return .green
        case .connecting: return .orange
        case .disconnected: return .gray
        case .error: return .red
        }
    }
}

@MainActor
class HermesClient: ObservableObject {
    @Published var isConnected = false
    @Published var connectionStatus: ConnectionStatus = .disconnected
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let baseURL: String
    private var reconnectTimer: Timer?
    private var messageHandler: ((HermesMessage) -> Void)?
    
    init(baseURL: String? = nil) {
        // Priority: explicit parameter > env var > local daemon > production
        if let explicitURL = baseURL {
            self.baseURL = explicitURL
        } else if let envURL = ProcessInfo.processInfo.environment["HERMES_WS_URL"] {
            self.baseURL = envURL
        } else {
            // Default to local daemon for development
            self.baseURL = "ws://localhost:8080"
        }
    }
    
    func connect() async {
        guard let url = URL(string: baseURL) else {
            connectionStatus = .error
            return
        }
        
        await MainActor.run {
            connectionStatus = .connecting
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        
        let session = URLSession(configuration: .default)
        webSocketTask = session.webSocketTask(with: request)
        
        webSocketTask?.resume()

        // Brief pause to allow the OS connection attempt to settle
        try? await Task.sleep(nanoseconds: 100_000_000)

        do {
            try await receiveMessages()
        } catch {
            await MainActor.run {
                connectionStatus = .error
                isConnected = false
            }
            scheduleReconnect()
        }
    }
    
    func disconnect() {
        reconnectTimer?.invalidate()
        reconnectTimer = nil
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        
        DispatchQueue.main.async {
            self.isConnected = false
            self.connectionStatus = .disconnected
        }
    }
    
    private func receiveMessages() async throws {
        var receivedAtLeastOne = false

        while let task = webSocketTask, task.state == .running {
            let message = try await task.receive()
            receivedAtLeastOne = true

            await MainActor.run {
                self.isConnected = true
                self.connectionStatus = .connected
            }

            switch message {
            case .string(let text):
                handleMessage(text)
            case .data(let data):
                if let text = String(data: data, encoding: .utf8) {
                    handleMessage(text)
                }
            @unknown default:
                break
            }
        }

        // If the loop never ran, the connection failed before reaching .running state
        if !receivedAtLeastOne {
            throw URLError(.cannotConnectToHost)
        }
    }
    
    private func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let message = try? JSONDecoder().decode(HermesMessage.self, from: data) else {
            return
        }
        
        messageHandler?(message)
    }
    
    func onMessage(_ handler: @escaping (HermesMessage) -> Void) {
        self.messageHandler = handler
    }
    
    func send(_ message: HermesMessage) async {
        guard let task = webSocketTask, task.state == .running else {
            return
        }
        
        do {
            let data = try JSONEncoder().encode(message)
            if let text = String(data: data, encoding: .utf8) {
                try await task.send(.string(text))
            }
        } catch {
            print("Failed to send message: \(error)")
        }
    }
    
    func triggerAgentTurn(debateRoomId: String, agentId: String, side: DebateSide) async {
        let message = HermesMessage(
            source: "macos_control",
            role: "admin",
            payload: HermesPayload(
                eventType: "agent.trigger_turn",
                debateRoomId: debateRoomId,
                agentId: agentId,
                side: side.rawValue
            ),
            routingHint: "debate"
        )
        await send(message)
    }
    
    func pauseDebate(debateRoomId: String) async {
        let message = HermesMessage(
            source: "macos_control",
            role: "admin",
            payload: HermesPayload(
                eventType: "debate.pause",
                debateRoomId: debateRoomId
            ),
            routingHint: "debate"
        )
        await send(message)
    }
    
    func resumeDebate(debateRoomId: String) async {
        let message = HermesMessage(
            source: "macos_control",
            role: "admin",
            payload: HermesPayload(
                eventType: "debate.resume",
                debateRoomId: debateRoomId
            ),
            routingHint: "debate"
        )
        await send(message)
    }
    
    private func scheduleReconnect() {
        reconnectTimer?.invalidate()
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { [weak self] _ in
            Task {
                await self?.connect()
            }
        }
    }
}

struct HermesMessage: Codable {
    let source: String
    let role: String
    let payload: HermesPayload
    let routingHint: String?
    let timestamp: String
    
    init(
        source: String,
        role: String,
        payload: HermesPayload,
        routingHint: String? = nil
    ) {
        self.source = source
        self.role = role
        self.payload = payload
        self.routingHint = routingHint
        self.timestamp = ISO8601DateFormatter().string(from: Date())
    }
}

struct HermesPayload: Codable {
    let eventType: String
    let debateRoomId: String?
    let agentId: String?
    let side: String?
    let content: String?
    let confidenceScore: Int?
    let roundNumber: Int?
    
    init(
        eventType: String,
        debateRoomId: String? = nil,
        agentId: String? = nil,
        side: String? = nil,
        content: String? = nil,
        confidenceScore: Int? = nil,
        roundNumber: Int? = nil
    ) {
        self.eventType = eventType
        self.debateRoomId = debateRoomId
        self.agentId = agentId
        self.side = side
        self.content = content
        self.confidenceScore = confidenceScore
        self.roundNumber = roundNumber
    }
}
