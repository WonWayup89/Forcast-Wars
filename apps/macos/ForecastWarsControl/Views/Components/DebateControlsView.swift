import SwiftUI

// MARK: - Debate Controls View

struct DebateControlsView: View {
    @EnvironmentObject var appState: AppState
    @Binding var selectedDebateId: UUID?
    
    @State private var showLaunchDebate = false
    @State private var showPauseConfirmation = false
    @State private var showStopConfirmation = false
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("Active Debates")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                
                Spacer()
                
                // Launch Button
                Button(action: { showLaunchDebate = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text("New Debate")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(FWColors.cyan)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            
            // Active Debates List
            if appState.debateEngine.activeDebates.isEmpty {
                EmptyDebateState()
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(appState.debateEngine.activeDebates) { debate in
                            DebateControlCard(
                                debate: debate,
                                isSelected: selectedDebateId == debate.id,
                                onSelect: { selectedDebateId = debate.id },
                                onPause: { appState.debateEngine.pauseDebate(id: debate.id) },
                                onResume: { appState.debateEngine.resumeDebate(id: debate.id) },
                                onStop: { showStopConfirmation = true }
                            )
                        }
                    }
                }
                .frame(maxHeight: 300)
            }
            
            // Cost Summary
            CostSummaryCard(
                totalCost: appState.debateEngine.activeDebates.reduce(0) { $0 + $1.totalCostUsd },
                activeDebates: appState.debateEngine.totalActiveDebates,
                totalSpectators: appState.debateEngine.totalSpectators
            )
        }
        .padding(20)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $showLaunchDebate) {
            LaunchDebateView()
        }
        .alert("Stop Debate?", isPresented: $showStopConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Stop", role: .destructive) {
                if let id = selectedDebateId {
                    appState.debateEngine.stopDebate(id: id)
                    selectedDebateId = nil
                }
            }
        } message: {
            Text("This will permanently end the debate. All progress will be saved.")
        }
    }
}

// MARK: - Debate Control Card

struct DebateControlCard: View {
    let debate: RunningDebate
    let isSelected: Bool
    let onSelect: () -> Void
    let onPause: () -> Void
    let onResume: () -> Void
    let onStop: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(debate.topic)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                            .lineLimit(1)
                        
                        HStack(spacing: 8) {
                            StatusBadge(
                                status: debate.status.rawValue.capitalized,
                                color: statusColor(for: debate.status)
                            )
                            
                            Text("Round \(debate.currentRound)/\(debate.totalRounds)")
                                .font(.system(size: 11))
                                .foregroundColor(FWColors.textMuted)
                        }
                    }
                    
                    Spacer()
                    
                    // Spectator count
                    HStack(spacing: 4) {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 10))
                        Text("\(debate.spectators)")
                            .font(.system(size: 11))
                    }
                    .foregroundColor(FWColors.textMuted)
                }
                
                // Agents
                HStack(spacing: 12) {
                    // Affirmative
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text(debate.affirmativeAgent.name)
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.textSecondary)
                    }
                    
                    Text("vs")
                        .font(.system(size: 11))
                        .foregroundColor(FWColors.textMuted)
                    
                    // Negative
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text(debate.negativeAgent.name)
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.textSecondary)
                    }
                    
                    Spacer()
                    
                    // Cost
                    Text("$")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundColor(.green) +
                    Text(String(format: "%.3f", debate.totalCostUsd))
                        .font(.system(size: 11, design: .rounded))
                        .foregroundColor(.green)
                }
                
                // Controls (only when selected)
                if isSelected {
                    HStack(spacing: 8) {
                        if debate.status == .active {
                            ControlButton(
                                icon: "pause.fill",
                                color: .orange,
                                action: onPause
                            )
                        } else if debate.status == .paused {
                            ControlButton(
                                icon: "play.fill",
                                color: .green,
                                action: onResume
                            )
                        }
                        
                        ControlButton(
                            icon: "stop.fill",
                            color: .red,
                            action: onStop
                        )
                        
                        Spacer()
                    }
                    .padding(.top, 4)
                }
            }
            .padding(16)
            .background(isSelected ? FWColors.cyan.opacity(0.1) : FWColors.glassBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? FWColors.cyan : (isHovered ? FWColors.glassBorderHover : Color.clear), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
    
    private func statusColor(for status: RunningDebateStatus) -> Color {
        switch status {
        case .pending:
            return .gray
        case .active:
            return .green
        case .paused:
            return .orange
        case .completed:
            return .blue
        case .cancelled:
            return .red
        }
    }
}

// MARK: - Control Button

struct ControlButton: View {
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State

struct EmptyDebateState: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundColor(FWColors.textMuted.opacity(0.5))
            
            Text("No Active Debates")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(FWColors.textMuted)
            
            Text("Launch a new debate to get started")
                .font(.system(size: 13))
                .foregroundColor(FWColors.textMuted.opacity(0.7))
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Cost Summary Card

struct CostSummaryCard: View {
    let totalCost: Double
    let activeDebates: Int
    let totalSpectators: Int
    
    var body: some View {
        HStack(spacing: 20) {
            // Cost
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Cost")
                    .font(.system(size: 11))
                    .foregroundColor(FWColors.textMuted)
                
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("$")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.green)
                    Text(String(format: "%.3f", totalCost))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                }
            }
            
            Divider()
                .frame(height: 30)
            
            // Active
            VStack(alignment: .leading, spacing: 4) {
                Text("Active")
                    .font(.system(size: 11))
                    .foregroundColor(FWColors.textMuted)
                
                Text("\(activeDebates)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
            }
            
            Divider()
                .frame(height: 30)
            
            // Spectators
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 10))
                    Text("Spectators")
                        .font(.system(size: 11))
                        .foregroundColor(FWColors.textMuted)
                }
                
                Text("\(totalSpectators)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(FWColors.violet)
            }
            
            Spacer()
        }
        .padding(16)
        .background(FWColors.glassBackground.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(FWColors.glassBorder, lineWidth: 1)
        )
    }
}

// MARK: - Preview

struct DebateControlsView_Previews: PreviewProvider {
    static var previews: some View {
        DebateControlsView(selectedDebateId: .constant(nil))
            .environmentObject(AppState())
            .padding()
            .background(FWColors.backgroundGradient)
    }
}
