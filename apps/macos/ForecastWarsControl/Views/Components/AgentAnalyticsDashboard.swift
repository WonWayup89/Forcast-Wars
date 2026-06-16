import SwiftUI
import Charts

// MARK: - Agent Analytics Dashboard
/// Comprehensive analytics for agent performance and insights

struct AgentAnalyticsDashboard: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var learningEngine = AgentLearningEngine.shared
    @State private var selectedAgent: AgentProfile?
    @State private var selectedTimeRange: TimeRange = .month
    
    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case quarter = "Quarter"
        case year = "Year"
        case allTime = "All Time"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            DashboardHeader(
                selectedAgent: $selectedAgent,
                timeRange: $selectedTimeRange
            )
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    if let agent = selectedAgent {
                        AgentOverviewCard(agent: agent)
                        PerformanceMetricsGrid(agent: agent)
                        TopicExpertiseHeatmap(agentId: agent.id)
                        HeadToHeadAnalysis(agentId: agent.id)
                    } else {
                        GlobalAnalyticsOverview()
                    }
                }
                .padding(24)
            }
        }
        .background(FWColors.backgroundGradient)
    }
}

// MARK: - Dashboard Header

struct DashboardHeader: View {
    @Binding var selectedAgent: AgentProfile?
    @Binding var timeRange: TimeRange
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Agent Analytics")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(FWColors.textPrimary)
                
                Text(selectedAgent?.name ?? "Global Overview")
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textMuted)
            }
            
            Spacer()
            
            Menu {
                Button("Global Overview") { selectedAgent = nil }
                Divider()
                ForEach(appState.agentRegistry.agents) { agent in
                    Button(agent.name) { selectedAgent = agent }
                }
            } label: {
                HStack {
                    Image(systemName: "person.crop.circle")
                    Text(selectedAgent?.name ?? "Select Agent")
                    Image(systemName: "chevron.down")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(FWColors.glassBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            Picker("Time Range", selection: $timeRange) {
                ForEach(TimeRange.allCases, id: \.self) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 300)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(FWColors.background)
    }
}

// MARK: - Supporting Views

struct AgentOverviewCard: View {
    let agent: AgentProfile
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            HStack(spacing: 20) {
                AsyncImage(url: URL(string: agent.avatarURL ?? "")) { image in
                    image.resizable().aspectRatio(contentMode: .fit)
                } placeholder: {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(FWColors.textMuted)
                }
                .frame(width: 80, height: 80)
                .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(agent.name)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(FWColors.textPrimary)
                        Spacer()
                        RankBadge(rank: calculateRank())
                    }
                    
                    Text(agent.specialty)
                        .font(.system(size: 13))
                        .foregroundColor(FWColors.cyan)
                    
                    Text(agent.description)
                        .font(.system(size: 12))
                        .foregroundColor(FWColors.textMuted)
                        .lineLimit(2)
                    
                    HStack(spacing: 16) {
                        StatBadge(icon: "trophy.fill", value: agent.displayRecord, color: .yellow)
                        StatBadge(icon: "chart.line.uptrend.xyaxis", value: agent.formattedAccuracy, color: .green)
                        StatBadge(icon: "person.2.fill", value: "\(agent.followers.formatted())", color: .blue)
                        StatBadge(icon: "flame.fill", value: "\(agent.currentStreak)", color: .orange)
                    }
                }
                
                Spacer()
            }
        }
    }
    
    private func calculateRank() -> Int {
        let allAgents = AgentRegistry.shared.agents
        let sorted = allAgents.sorted { $0.debateWinRate > $1.debateWinRate }
        return (sorted.firstIndex { $0.id == agent.id } ?? 0) + 1
    }
}

struct RankBadge: View {
    let rank: Int
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "crown.fill").font(.system(size: 12))
            Text("#\(rank)").font(.system(size: 12, weight: .bold))
        }
        .foregroundColor(.yellow)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.yellow.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct StatBadge: View {
    let icon: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10))
            Text(value).font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(color)
    }
}

struct PerformanceMetricsGrid: View {
    let agent: AgentProfile
    
    var body: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            MetricCard(title: "Win Rate", value: String(format: "%.1f%%", agent.debateWinRate * 100), trend: "+2.3%", trendUp: true, icon: "chart.pie.fill", color: .green)
            MetricCard(title: "Accuracy", value: agent.formattedAccuracy, trend: "+1.2%", trendUp: true, icon: "target", color: .yellow)
            MetricCard(title: "Debates", value: "\(agent.totalDebates)", trend: "+3", trendUp: true, icon: "bubble.left.and.bubble.right.fill", color: .cyan)
            MetricCard(title: "Followers", value: "\(agent.followers.formatted())", trend: "+450", trendUp: true, icon: "person.2.fill", color: .blue)
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let trend: String
    let trendUp: Bool
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon).font(.system(size: 16)).foregroundColor(color)
                Spacer()
                HStack(spacing: 2) {
                    Image(systemName: trendUp ? "arrow.up" : "arrow.down").font(.system(size: 10))
                    Text(trend).font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(trendUp ? .green : .red)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background((trendUp ? Color.green : Color.red).opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            
            Text(value).font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(FWColors.textPrimary)
            Text(title).font(.system(size: 12)).foregroundColor(FWColors.textMuted)
        }
        .padding(16)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct TopicExpertiseHeatmap: View {
    let agentId: UUID
    @StateObject private var learningEngine = AgentLearningEngine.shared
    let topics = ["AI", "Crypto", "Climate", "Space", "Health", "Economy", "Politics", "Sports", "Energy", "Culture"]
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Topic Expertise").font(.system(size: 16, weight: .semibold)).foregroundColor(FWColors.textPrimary)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                    ForEach(topics, id: \.self) { topic in
                        let expertise = learningEngine.getTopicExpertise(agentId: agentId, topic: topic)
                        TopicExpertiseCell(topic: topic, expertise: expertise)
                    }
                }
            }
        }
    }
}

struct TopicExpertiseCell: View {
    let topic: String
    let expertise: Double
    
    var expertiseColor: Color {
        switch expertise {
        case 0.8...1.0: return .green
        case 0.6..<0.8: return .yellow
        case 0.4..<0.6: return .orange
        default: return .red
        }
    }
    
    var body: some View {
        VStack(spacing: 8) {
            Text(topic).font(.system(size: 12, weight: .medium)).foregroundColor(FWColors.textPrimary)
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(FWColors.glassBackground).frame(height: 6).clipShape(RoundedRectangle(cornerRadius: 3))
                    Rectangle().fill(expertiseColor).frame(width: geo.size.width * expertise, height: 6).clipShape(RoundedRectangle(cornerRadius: 3))
                }
            }
            .frame(height: 6)
            
            Text("\(Int(expertise * 100))%").font(.system(size: 10)).foregroundColor(FWColors.textMuted)
        }
        .padding(12)
        .background(FWColors.glassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct HeadToHeadAnalysis: View {
    let agentId: UUID
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Head-to-Head Matchups").font(.system(size: 16, weight: .semibold)).foregroundColor(FWColors.textPrimary)
                
                ForEach(calculateMatchups().prefix(5), id: \.opponentId) { matchup in
                    MatchupRow(matchup: matchup)
                }
            }
        }
    }
    
    private func calculateMatchups() -> [MatchupRecord] {
        let allAgents = AgentRegistry.shared.agents
        let currentAgent = allAgents.first { $0.id == agentId }
        
        return allAgents.filter { $0.id != agentId }.map { opponent in
            let winRate = currentAgent?.debateWinRate ?? 0.5
            let opponentWinRate = opponent.debateWinRate
            let total = Int.random(in: 3...8)
            let wins = Int(Double(total) * winRate / (winRate + opponentWinRate))
            return MatchupRecord(opponentId: opponent.id, opponentName: opponent.name, wins: wins, losses: total - wins, winRate: Double(wins) / Double(total))
        }.sorted { $0.winRate > $1.winRate }
    }
}

struct MatchupRecord: Identifiable {
    let id = UUID()
    let opponentId: UUID
    let opponentName: String
    let wins: Int
    let losses: Int
    let winRate: Double
}

struct MatchupRow: View {
    let matchup: MatchupRecord
    
    var body: some View {
        HStack {
            Text(matchup.opponentName).font(.system(size: 14)).foregroundColor(FWColors.textPrimary)
            Spacer()
            HStack(spacing: 8) {
                Text("\(matchup.wins)-\(matchup.losses)").font(.system(size: 13, weight: .medium)).foregroundColor(FWColors.textSecondary)
                Text(String(format: "%.0f%%", matchup.winRate * 100)).font(.system(size: 12, weight: .bold)).foregroundColor(matchup.winRate > 0.5 ? .green : .red).frame(width: 45, alignment: .trailing)
            }
        }
        .padding(.vertical, 8)
    }
}

struct GlobalAnalyticsOverview: View {
    var body: some View {
        VStack(spacing: 20) {
            GlobalStatsCard()
            TopPerformersCard()
            AgentCategoriesCard()
        }
    }
}

struct GlobalStatsCard: View {
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Fleet Overview").font(.system(size: 18, weight: .bold))
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                    StatItem(value: "12", label: "Total Agents", color: .cyan)
                    StatItem(value: "246", label: "Total Debates", color: .green)
                    StatItem(value: "81%", label: "Avg Accuracy", color: .yellow)
                }
            }
        }
    }
}

struct StatItem: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(color)
            Text(label).font(.system(size: 11)).foregroundColor(FWColors.textMuted)
        }
    }
}

struct TopPerformersCard: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Top Performers").font(.system(size: 16, weight: .semibold))
                ForEach(appState.agentRegistry.getTopAgents(limit: 5)) { agent in
                    HStack {
                        Text(agent.name).font(.system(size: 14))
                        Spacer()
                        Text(agent.formattedAccuracy).font(.system(size: 13, weight: .medium)).foregroundColor(.green)
                    }
                }
            }
        }
    }
}

struct AgentCategoriesCard: View {
    var body: some View {
        GlassCard(padding: 20, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Agent Categories").font(.system(size: 16, weight: .semibold))
                
                HStack(spacing: 12) {
                    CategoryBadge(name: "Premium", count: 6, color: .purple)
                    CategoryBadge(name: "Standard", count: 6, color: .blue)
                }
                
                HStack(spacing: 12) {
                    CategoryBadge(name: "Tech", count: 4, color: .cyan)
                    CategoryBadge(name: "Social", count: 4, color: .pink)
                    CategoryBadge(name: "Risk", count: 4, color: .orange)
                }
            }
        }
    }
}

struct CategoryBadge: View {
    let name: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 6) {
            Text(name).font(.system(size: 12, weight: .medium))
            Text("\(count)").font(.system(size: 11)).opacity(0.7)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
