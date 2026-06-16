import SwiftUI

// MARK: - Launch Debate View

struct LaunchDebateView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    @State private var topic = ""
    @State private var selectedAffirmativeId: UUID?
    @State private var selectedNegativeId: UUID?
    @State private var rounds = 3
    @State private var isLaunching = false
    @State private var errorMessage: String?
    @State private var showSuccess = false
    
    private var agents: [AgentProfile] {
        appState.agentRegistry.agents.filter { $0.isActive }
    }
    
    private var canLaunch: Bool {
        !topic.isEmpty && 
        selectedAffirmativeId != nil && 
        selectedNegativeId != nil &&
        selectedAffirmativeId != selectedNegativeId &&
        !isLaunching
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Launch Debate")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(FWColors.textMuted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            ScrollView {
                VStack(spacing: 24) {
                    // Topic Input
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Debate Topic")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(FWColors.textSecondary)
                        
                        ZStack(alignment: .topLeading) {
                            if topic.isEmpty {
                                Text("Enter debate topic...")
                                    .font(.system(size: 16))
                                    .foregroundColor(FWColors.textMuted)
                                    .padding(12)
                                    .allowsHitTesting(false)
                            }
                            
                            TextEditor(text: $topic)
                                .font(.system(size: 16))
                                .foregroundColor(FWColors.textPrimary)
                                .scrollContentBackground(.hidden)
                                .background(Color.clear)
                                .padding(8)
                                .frame(height: 80)
                        }
                        .padding(4)
                        .background(FWColors.glassBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(FWColors.glassBorderHover, lineWidth: 1)
                        )
                    }
                    
                    // Agent Selection
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Select Agents")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(FWColors.textSecondary)
                        
                        // Affirmative Agent
                        AgentSelectorCard(
                            title: "Affirmative (Pro)",
                            color: .green,
                            selectedAgentId: $selectedAffirmativeId,
                            agents: agents
                        )
                        
                        // VS Divider
                        HStack {
                            Line()
                            Text("VS")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(FWColors.textMuted)
                                .padding(.horizontal, 12)
                            Line()
                        }
                        
                        // Negative Agent
                        AgentSelectorCard(
                            title: "Negative (Con)",
                            color: .red,
                            selectedAgentId: $selectedNegativeId,
                            agents: agents
                        )
                    }
                    
                    // Rounds Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Rounds")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(FWColors.textSecondary)
                        
                        HStack(spacing: 12) {
                            ForEach([1, 2, 3, 5], id: \.self) { num in
                                RoundButton(
                                    rounds: num,
                                    isSelected: rounds == num
                                ) {
                                    withAnimation(.spring(response: 0.3)) {
                                        rounds = num
                                    }
                                }
                            }
                        }
                    }
                    
                    // Cost Estimate
                    CostEstimateCard(
                        estimatedCost: calculateEstimatedCost(),
                        modelBreakdown: getModelBreakdown()
                    )
                    
                    // Error Message
                    if let error = errorMessage {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundColor(.red)
                        }
                        .padding(12)
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    
                    // Success Message
                    if showSuccess {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Debate launched successfully!")
                                .font(.system(size: 13))
                                .foregroundColor(.green)
                        }
                        .padding(12)
                        .background(Color.green.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    
                    Spacer(minLength: 40)
                    
                    // Launch Button
                    Button(action: launchDebate) {
                        HStack {
                            if isLaunching {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "play.fill")
                            }
                            
                            Text(isLaunching ? "Launching..." : "Launch Debate")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: canLaunch ? [FWColors.cyan, FWColors.violet] : [.gray],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canLaunch)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .frame(width: 500, height: 700)
        .background(FWColors.backgroundGradient)
    }
    
    private func launchDebate() {
        guard let affirmativeId = selectedAffirmativeId,
              let negativeId = selectedNegativeId else { return }
        
        isLaunching = true
        errorMessage = nil
        
        Task {
            do {
                let debate = try await appState.debateEngine.startDebate(
                    topic: topic,
                    affirmativeAgentId: affirmativeId,
                    negativeAgentId: negativeId,
                    rounds: rounds
                )
                
                await MainActor.run {
                    isLaunching = false
                    showSuccess = true
                    
                    // Auto-dismiss after success
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        dismiss()
                    }
                }
            } catch {
                await MainActor.run {
                    isLaunching = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    private func calculateEstimatedCost() -> Double {
        // Rough estimate: $0.01-0.05 per argument depending on models
        let argumentsPerRound = 2
        let totalArguments = argumentsPerRound * rounds
        let avgCostPerArgument = 0.025
        return Double(totalArguments) * avgCostPerArgument
    }
    
    private func getModelBreakdown() -> String {
        guard let affId = selectedAffirmativeId,
              let negId = selectedNegativeId else {
            return "Select agents to see model preferences"
        }
        
        let affAgent = agents.first { $0.id == affId }
        let negAgent = agents.first { $0.id == negId }
        
        let affModel = affAgent?.modelPreferences.first?.model ?? "Default"
        let negModel = negAgent?.modelPreferences.first?.model ?? "Default"
        
        return "Affirmative: \(affModel) • Negative: \(negModel)"
    }
}

// MARK: - Agent Selector Card

struct AgentSelectorCard: View {
    let title: String
    let color: Color
    @Binding var selectedAgentId: UUID?
    let agents: [AgentProfile]
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Selected Agent or Placeholder
            Button(action: { isExpanded.toggle() }) {
                HStack(spacing: 16) {
                    // Color indicator
                    Circle()
                        .fill(color)
                        .frame(width: 12, height: 12)
                    
                    if let selectedId = selectedAgentId,
                       let agent = agents.first(where: { $0.id == selectedId }) {
                        // Selected agent info
                        VStack(alignment: .leading, spacing: 4) {
                            Text(agent.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(FWColors.textPrimary)
                            
                            Text(agent.specialty)
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.textMuted)
                        }
                        
                        Spacer()
                        
                        // Stats
                        HStack(spacing: 12) {
                            Label(agent.displayRecord, systemImage: "trophy.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.yellow)
                            
                            Label(agent.formattedAccuracy, systemImage: "chart.line.uptrend.xyaxis")
                                .font(.system(size: 11))
                                .foregroundColor(.green)
                        }
                    } else {
                        // Placeholder
                        Text("Select an agent...")
                            .font(.system(size: 16))
                            .foregroundColor(FWColors.textMuted)
                        
                        Spacer()
                    }
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textMuted)
                }
                .padding(16)
                .background(FWColors.glassBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(color.opacity(0.5), lineWidth: selectedAgentId != nil ? 2 : 1)
                )
            }
            .buttonStyle(.plain)
            
            // Dropdown list
            if isExpanded {
                VStack(spacing: 0) {
                    ForEach(agents) { agent in
                        Button(action: {
                            selectedAgentId = agent.id
                            isExpanded = false
                        }) {
                            HStack(spacing: 12) {
                                Text(agent.name)
                                    .font(.system(size: 14))
                                    .foregroundColor(FWColors.textPrimary)
                                
                                Text(agent.specialty)
                                    .font(.system(size: 12))
                                    .foregroundColor(FWColors.textMuted)
                                
                                Spacer()
                                
                                Text(agent.displayRecord)
                                    .font(.system(size: 11))
                                    .foregroundColor(FWColors.textMuted)
                                
                                if selectedAgentId == agent.id {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12))
                                        .foregroundColor(color)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(selectedAgentId == agent.id ? color.opacity(0.1) : Color.clear)
                        }
                        .buttonStyle(.plain)
                        
                        if agent.id != agents.last?.id {
                            Divider()
                                .padding(.horizontal, 16)
                        }
                    }
                }
                .background(FWColors.glassBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.top, 8)
            }
        }
    }
}

// MARK: - Round Button

struct RoundButton: View {
    let rounds: Int
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text("\(rounds) Round\(rounds == 1 ? "" : "s")")
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .white : FWColors.textPrimary)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? FWColors.cyan : FWColors.glassBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? Color.clear : FWColors.glassBorderHover, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Cost Estimate Card

struct CostEstimateCard: View {
    let estimatedCost: Double
    let modelBreakdown: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "dollarsign.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.green)
                
                Text("Estimated Cost")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                
                Spacer()
                
                Text(String(format: "%.3f", estimatedCost))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.green)
            }
            
            Text(modelBreakdown)
                .font(.system(size: 12))
                .foregroundColor(FWColors.textMuted)
                .lineLimit(1)
        }
        .padding(16)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Line

struct Line: View {
    var body: some View {
        Rectangle()
            .fill(FWColors.glassBorder)
            .frame(height: 1)
    }
}

// MARK: - Preview

struct LaunchDebateView_Previews: PreviewProvider {
    static var previews: some View {
        LaunchDebateView()
            .environmentObject(AppState())
    }
}
