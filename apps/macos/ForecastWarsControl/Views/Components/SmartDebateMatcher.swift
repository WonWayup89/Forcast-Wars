import SwiftUI

// MARK: - Smart Debate Matcher
/// AI-powered debate matching based on topic expertise and agent compatibility

struct SmartDebateMatcher: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var learningEngine = AgentLearningEngine.shared
    
    @State private var topic = ""
    @State private var selectedCategory: DebateCategory = .technology
    @State private var suggestions: [MatchupSuggestion] = []
    @State private var isAnalyzing = false
    @State private var showCustomMatchup = false
    
    enum DebateCategory: String, CaseIterable {
        case technology = "Technology"
        case economics = "Economics"
        case science = "Science"
        case politics = "Politics"
        case culture = "Culture"
        case climate = "Climate"
        case health = "Health"
        case custom = "Custom"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            MatcherHeader()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {
                    // Topic Input Section
                    TopicInputSection(
                        topic: $topic,
                        selectedCategory: $selectedCategory,
                        onAnalyze: analyzeMatchups
                    )
                    
                    // Category Quick Select
                    if topic.isEmpty {
                        CategoryQuickSelect(selectedCategory: $selectedCategory) { category in
                            topic = suggestedTopics(for: category).randomElement() ?? ""
                            analyzeMatchups()
                        }
                    }
                    
                    // Analysis Results
                    if isAnalyzing {
                        AnalysisLoadingView()
                    } else if !suggestions.isEmpty {
                        MatchupSuggestionsList(
                            suggestions: suggestions,
                            onSelect: launchSelectedMatchup
                        )
                    }
                    
                    // Manual Override
                    ManualMatchupSection(showCustomMatchup: $showCustomMatchup)
                }
                .padding(24)
            }
        }
        .background(FWColors.backgroundGradient)
        .sheet(isPresented: $showCustomMatchup) {
            CustomMatchupConfigurator(topic: topic)
        }
    }
    
    private func analyzeMatchups() {
        guard !topic.isEmpty else { return }
        
        isAnalyzing = true
        suggestions = []
        
        Task {
            // Get AI-powered matchup suggestions
            let newSuggestions = await generateMatchupSuggestions(topic: topic)
            
            await MainActor.run {
                suggestions = newSuggestions
                isAnalyzing = false
            }
        }
    }
    
    private func generateMatchupSuggestions(topic: String) async -> [MatchupSuggestion] {
        var results: [MatchupSuggestion] = []
        
        // Method 1: Expertise-based matching
        if let (affId, negId) = learningEngine.findBestMatch(topic: topic) {
            if let analysis = createMatchupAnalysis(agentA: affId, agentB: negId, topic: topic) {
                results.append(MatchupSuggestion(
                    id: UUID(),
                    type: .expertiseBased,
                    affirmativeId: affId,
                    negativeId: negId,
                    analysis: analysis,
                    reason: "Best domain experts for this topic"
                ))
            }
        }
        
        // Method 2: Balanced perspective matching
        if let (affId, negId) = learningEngine.suggestBalancedMatch(topic: topic) {
            if !results.contains(where: { ($0.affirmativeId == affId && $0.negativeId == negId) }) {
                if let analysis = createMatchupAnalysis(agentA: affId, agentB: negId, topic: topic) {
                    results.append(MatchupSuggestion(
                        id: UUID(),
                        type: .balanced,
                        affirmativeId: affId,
                        negativeId: negId,
                        analysis: analysis,
                        reason: "Balanced pro/con perspectives"
                    ))
                }
            }
        }
        
        // Method 3: Underdog matchup (lower win rate vs higher)
        let allAgents = AgentRegistry.shared.agents
        if let underdog = allAgents.min(by: { $0.debateWinRate < $1.debateWinRate }),
           let champion = allAgents.max(by: { $0.debateWinRate < $1.debateWinRate }),
           underdog.id != champion.id {
            if !results.contains(where: { $0.affirmativeId == underdog.id || $0.negativeId == underdog.id }) {
                if let analysis = createMatchupAnalysis(agentA: champion.id, agentB: underdog.id, topic: topic) {
                    results.append(MatchupSuggestion(
                        id: UUID(),
                        type: .underdog,
                        affirmativeId: champion.id,
                        negativeId: underdog.id,
                        analysis: analysis,
                        reason: "Champion vs rising challenger"
                    ))
                }
            }
        }
        
        // Method 4: Same specialty rivalry
        let agentsBySpecialty = Dictionary(grouping: allAgents) { $0.specialty }
        for (_, agents) in agentsBySpecialty where agents.count >= 2 {
            if let first = agents.first, let second = agents.dropFirst().first {
                if !results.contains(where: { 
                    ($0.affirmativeId == first.id && $0.negativeId == second.id) ||
                    ($0.affirmativeId == second.id && $0.negativeId == first.id)
                }) {
                    if let analysis = createMatchupAnalysis(agentA: first.id, agentB: second.id, topic: topic) {
                        results.append(MatchupSuggestion(
                            id: UUID(),
                            type: .specialtyRivalry,
                            affirmativeId: first.id,
                            negativeId: second.id,
                            analysis: analysis,
                            reason: "Same-domain expert rivalry"
                        ))
                    }
                    break // Only add one specialty rivalry
                }
            }
        }
        
        return results
    }
    
    private func createMatchupAnalysis(agentA: UUID, agentB: UUID, topic: String) -> MatchupAnalysis? {
        return learningEngine.getDebateMatchupAnalysis(agentA: agentA, agentB: agentB, topic: topic)
    }
    
    private func launchSelectedMatchup(_ suggestion: MatchupSuggestion) {
        // Launch debate with selected matchup
        Task {
            do {
                _ = try await appState.debateEngine.startDebate(
                    topic: topic,
                    affirmativeAgentId: suggestion.affirmativeId,
                    negativeAgentId: suggestion.negativeId,
                    rounds: suggestion.analysis.recommendedRounds
                )
            } catch {
                print("Failed to launch debate: \(error)")
            }
        }
    }
    
    private func suggestedTopics(for category: DebateCategory) -> [String] {
        switch category {
        case .technology:
            return [
                "Will AGI be achieved by 2030?",
                "Is cryptocurrency the future of finance?",
                "Should AI be regulated by governments?",
                "Will quantum computing break encryption?",
                "Is the metaverse a viable platform?"
            ]
        case .economics:
            return [
                "Will inflation drop below 3% in 2025?",
                "Is a recession coming in the next year?",
                "Should universal basic income be implemented?",
                "Will housing prices crash?",
                "Is the stock market overvalued?"
            ]
        case .science:
            return [
                "Will humans land on Mars by 2035?",
                "Is nuclear fusion viable by 2040?",
                "Should we prioritize space exploration?",
                "Will we discover alien life by 2050?",
                "Is CRISPR gene editing ethically sound?"
            ]
        case .politics:
            return [
                "Will climate legislation pass this year?",
                "Is democracy in decline globally?",
                "Should voting be mandatory?",
                "Will geopolitical tensions escalate?",
                "Is social media bad for democracy?"
            ]
        case .culture:
            return [
                "Will remote work become permanent?",
                "Is traditional education obsolete?",
                "Will streaming kill cinemas?",
                "Is social media harming mental health?",
                "Will VR replace physical travel?"
            ]
        case .climate:
            return [
                "Will we limit warming to 1.5°C?",
                "Is renewable energy sufficient?",
                "Should nuclear power expand?",
                "Will carbon capture scale?",
                "Is individual action effective?"
            ]
        case .health:
            return [
                "Will cancer be cured by 2050?",
                "Is personalized medicine the future?",
                "Should healthcare be universal?",
                "Will longevity research succeed?",
                "Is mental health the next pandemic?"
            ]
        case .custom:
            return []
        }
    }
}

// MARK: - Supporting Views

struct MatcherHeader: View {
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Smart Debate Matcher")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                Text("AI-powered agent pairing")
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textMuted)
            }
            
            Spacer()
            
            Image(systemName: "wand.and.stars")
                .font(.system(size: 28))
                .foregroundColor(FWColors.cyan)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(FWColors.background)
    }
}

struct TopicInputSection: View {
    @Binding var topic: String
    @Binding var selectedCategory: SmartDebateMatcher.DebateCategory
    let onAnalyze: () -> Void
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Debate Topic")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                ZStack(alignment: .topLeading) {
                    if topic.isEmpty {
                        Text("Enter a topic for debate...")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                            .padding(12)
                            .allowsHitTesting(false)
                    }
                    
                    TextEditor(text: $topic)
                        .font(.system(size: 14))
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
                
                HStack {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SmartDebateMatcher.DebateCategory.allCases, id: \.self) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 150)
                    
                    Spacer()
                    
                    Button(action: onAnalyze) {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                            Text("Find Matchups")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            LinearGradient(
                                colors: topic.isEmpty ? [.gray] : [FWColors.cyan, FWColors.violet],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .disabled(topic.isEmpty)
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct CategoryQuickSelect: View {
    @Binding var selectedCategory: SmartDebateMatcher.DebateCategory
    let onSelect: (SmartDebateMatcher.DebateCategory) -> Void
    
    let categories: [(SmartDebateMatcher.DebateCategory, String, Color)] = [
        (.technology, "cpu", .cyan),
        (.economics, "chart.line.uptrend.xyaxis", .green),
        (.science, "atom", .purple),
        (.politics, "building.columns", .orange),
        (.culture, "theatermasks", .pink),
        (.climate, "leaf", .green),
        (.health, "heart.text.square", .red)
    ]
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Quick Start by Category")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                    ForEach(categories, id: \.0) { category, icon, color in
                        Button(action: { onSelect(category) }) {
                            VStack(spacing: 8) {
                                Image(systemName: icon)
                                    .font(.system(size: 24))
                                    .foregroundColor(color)
                                Text(category.rawValue)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(FWColors.textPrimary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(FWColors.glassBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(selectedCategory == category ? color : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct AnalysisLoadingView: View {
    @State private var progress: Double = 0
    @State private var currentStep = 0
    let steps = [
        "Analyzing topic domain...",
        "Matching agent expertise...",
        "Calculating compatibility...",
        "Optimizing for engagement..."
    ]
    
    var body: some View {
        GlassCard(padding: 40, cornerRadius: 16) {
            VStack(spacing: 24) {
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: FWColors.cyan))
                
                Text(steps[currentStep])
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textSecondary)
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(FWColors.glassBackground)
                            .frame(height: 4)
                            .clipShape(RoundedRectangle(cornerRadius: 2))
                        
                        Rectangle()
                            .fill(FWColors.cyan)
                            .frame(width: geo.size.width * progress, height: 4)
                            .clipShape(RoundedRectangle(cornerRadius: 2))
                    }
                }
                .frame(height: 4)
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 2)) {
                progress = 1.0
            }
            Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
                if currentStep < steps.count - 1 {
                    currentStep += 1
                } else {
                    timer.invalidate()
                }
            }
        }
    }
}

struct MatchupSuggestionsList: View {
    let suggestions: [MatchupSuggestion]
    let onSelect: (MatchupSuggestion) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Suggested Matchups")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                
                Spacer()
                
                Text("\(suggestions.count) options")
                    .font(.system(size: 12))
                    .foregroundColor(FWColors.textMuted)
            }
            
            ForEach(suggestions) { suggestion in
                MatchupSuggestionCard(suggestion: suggestion, onSelect: onSelect)
            }
        }
    }
}

struct MatchupSuggestion: Identifiable {
    let id: UUID
    let type: SuggestionType
    let affirmativeId: UUID
    let negativeId: UUID
    let analysis: MatchupAnalysis
    let reason: String
    
    enum SuggestionType {
        case expertiseBased, balanced, underdog, specialtyRivalry
        
        var icon: String {
            switch self {
            case .expertiseBased: return "brain.head.profile"
            case .balanced: return "scale.3d"
            case .underdog: return "flame"
            case .specialtyRivalry: return "trophy"
            }
        }
        
        var color: Color {
            switch self {
            case .expertiseBased: return .purple
            case .balanced: return .cyan
            case .underdog: return .orange
            case .specialtyRivalry: return .yellow
            }
        }
    }
}

struct MatchupSuggestionCard: View {
    let suggestion: MatchupSuggestion
    let onSelect: (MatchupSuggestion) -> Void
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 12) {
            VStack(spacing: 12) {
                // Type badge
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: suggestion.type.icon)
                            .font(.system(size: 12))
                        Text(suggestion.reason)
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(suggestion.type.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(suggestion.type.color.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    
                    Spacer()
                    
                    // Win probability
                    HStack(spacing: 4) {
                        Text(String(format: "%.0f%%", suggestion.analysis.winProbabilityA * 100))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.green)
                        Text("vs")
                            .font(.system(size: 10))
                            .foregroundColor(FWColors.textMuted)
                        Text(String(format: "%.0f%%", suggestion.analysis.winProbabilityB * 100))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.orange)
                    }
                }
                
                // Agents
                HStack(spacing: 16) {
                    if let affAgent = appState.agentRegistry.getAgent(id: suggestion.affirmativeId) {
                        AgentMiniCard(agent: affAgent, side: .affirmative)
                    }
                    
                    Text("VS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(FWColors.textMuted)
                    
                    if let negAgent = appState.agentRegistry.getAgent(id: suggestion.negativeId) {
                        AgentMiniCard(agent: negAgent, side: .negative)
                    }
                }
                
                // Launch button
                Button(action: { onSelect(suggestion) }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Launch This Debate")
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: [FWColors.cyan, FWColors.violet],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct AgentMiniCard: View {
    let agent: AgentProfile
    let side: DebateSide
    
    var body: some View {
        HStack(spacing: 8) {
            AsyncImage(url: URL(string: agent.avatarURL ?? "")) { image in
                image.resizable().aspectRatio(contentMode: .fit)
            } placeholder: {
                Image(systemName: "person.circle")
                    .font(.system(size: 24))
                    .foregroundColor(FWColors.textMuted)
            }
            .frame(width: 32, height: 32)
            .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(agent.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(side == .affirmative ? Color.green : Color.red)
                        .frame(width: 6, height: 6)
                    Text(side == .affirmative ? "YES" : "NO")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(side == .affirmative ? .green : .red)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(agent.formattedAccuracy)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.green)
                Text(agent.displayRecord)
                    .font(.system(size: 9))
                    .foregroundColor(FWColors.textMuted)
            }
        }
        .padding(10)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .frame(maxWidth: .infinity)
    }
}

struct ManualMatchupSection: View {
    @Binding var showCustomMatchup: Bool
    
    var body: some View {
        Button(action: { showCustomMatchup = true }) {
            HStack {
                Image(systemName: "slider.horizontal.3")
                Text("Manual Agent Selection")
                Spacer()
                Image(systemName: "chevron.right")
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(FWColors.textSecondary)
            .padding(16)
            .background(FWColors.glassBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct CustomMatchupConfigurator: View {
    let topic: String
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState
    
    @State private var selectedAffirmative: AgentProfile?
    @State private var selectedNegative: AgentProfile?
    @State private var rounds = 3
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Topic display
                    GlassCard(padding: 16, cornerRadius: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Debate Topic")
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.textMuted)
                            Text(topic)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(FWColors.textPrimary)
                        }
                    }
                    
                    // Agent selection
                    AgentSelectionSection(
                        title: "Affirmative (YES)",
                        color: .green,
                        selectedAgent: $selectedAffirmative
                    )
                    
                    AgentSelectionSection(
                        title: "Negative (NO)",
                        color: .red,
                        selectedAgent: $selectedNegative
                    )
                    
                    // Rounds selector
                    RoundsSelector(rounds: $rounds)
                }
                .padding(24)
            }
            .navigationTitle("Custom Matchup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Launch") {
                        launchDebate()
                    }
                    .disabled(selectedAffirmative == nil || selectedNegative == nil)
                }
            }
        }
        .frame(width: 500, height: 600)
    }
    
    private func launchDebate() {
        guard let aff = selectedAffirmative, let neg = selectedNegative else { return }
        
        Task {
            do {
                _ = try await appState.debateEngine.startDebate(
                    topic: topic,
                    affirmativeAgentId: aff.id,
                    negativeAgentId: neg.id,
                    rounds: rounds
                )
                await MainActor.run {
                    dismiss()
                }
            } catch {
                print("Failed to launch: \(error)")
            }
        }
    }
}

struct AgentSelectionSection: View {
    let title: String
    let color: Color
    @Binding var selectedAgent: AgentProfile?
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 12) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle()
                        .fill(color)
                        .frame(width: 8, height: 8)
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(FWColors.textPrimary)
                }
                
                if let agent = selectedAgent {
                    HStack {
                        AgentMiniCard(agent: agent, side: .affirmative)
                        Spacer()
                        Button("Change") { selectedAgent = nil }
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.cyan)
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(appState.agentRegistry.agents) { agent in
                                Button(action: { selectedAgent = agent }) {
                                    VStack(spacing: 4) {
                                        AsyncImage(url: URL(string: agent.avatarURL ?? "")) { image in
                                            image.resizable().aspectRatio(contentMode: .fit)
                                        } placeholder: {
                                            Image(systemName: "person.circle")
                                                .font(.system(size: 32))
                                                .foregroundColor(FWColors.textMuted)
                                        }
                                        .frame(width: 48, height: 48)
                                        .clipShape(Circle())
                                        
                                        Text(agent.name)
                                            .font(.system(size: 10))
                                            .foregroundColor(FWColors.textPrimary)
                                    }
                                    .padding(8)
                                    .background(FWColors.glassBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct RoundsSelector: View {
    @Binding var rounds: Int
    let options = [1, 2, 3, 5]
    
    var body: some View {
        GlassCard(padding: 16, cornerRadius: 12) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Rounds")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                HStack(spacing: 12) {
                    ForEach(options, id: \.self) { num in
                        Button(action: { rounds = num }) {
                            Text("\(num) Round\(num == 1 ? "" : "s")")
                                .font(.system(size: 13, weight: rounds == num ? .semibold : .regular))
                                .foregroundColor(rounds == num ? .white : FWColors.textPrimary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(rounds == num ? FWColors.cyan : FWColors.glassBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
