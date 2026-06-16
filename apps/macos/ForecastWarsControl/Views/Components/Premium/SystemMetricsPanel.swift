import SwiftUI

// MARK: - System Metrics Panel (Bottom Bar)

struct SystemMetricsPanel: View {
    @EnvironmentObject var appState: AppState
    let onViewAllTasks: (() -> Void)?
    let onViewAllEvents: (() -> Void)?
    
    var body: some View {
        GlassCardPremium(
            style: .default,
            cornerRadius: 16,
            padding: 0,
            accentColor: .cyan
        ) {
            HStack(spacing: 0) {
                // Active Tasks Panel
                ActiveTasksPanel(onViewAll: onViewAllTasks)
                    .frame(width: 280)
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // System Activity Panel
                SystemActivityPanel()
                    .frame(width: 400)
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // Recent Events Panel
                RecentEventsPanel(onViewAll: onViewAllEvents)
                    .frame(width: 280)
                
                Divider()
                    .background(Color.white.opacity(0.08))
                
                // Constellation Legend
                ConstellationLegendPanel()
                    .frame(width: 200)
            }
        }
        .frame(height: 180)
    }
}

// MARK: - Active Tasks Panel

struct ActiveTasksPanel: View {
    @EnvironmentObject var appState: AppState
    let onViewAll: (() -> Void)?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("ACTIVE TASKS")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .tracking(1)
                
                Spacer()
                
                Button(action: { onViewAll?() }) {
                    Text("View All")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.cyan)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)
            
            // Task list
            VStack(spacing: 8) {
                SystemTaskRow(
                    icon: "play.fill",
                    name: "Debate Moderation",
                    detail: "AGI before 2032",
                    progress: 0.78,
                    color: .cyan
                )
                
                SystemTaskRow(
                    icon: "magnifyingglass",
                    name: "Evidence Gathering",
                    detail: "Quantum Computing",
                    progress: 0.81,
                    color: .green
                )
                
                SystemTaskRow(
                    icon: "doc.text",
                    name: "Content Generation",
                    detail: "Debate Summary",
                    progress: 0.92,
                    color: .blue
                )
                
                SystemTaskRow(
                    icon: "brain",
                    name: "Memory Consolidation",
                    detail: "Agent Learning",
                    progress: 0.45,
                    color: .purple
                )
                
                SystemTaskRow(
                    icon: "star.fill",
                    name: "Reputation Update",
                    detail: "Agent Scoring",
                    progress: 0.33,
                    color: .pink
                )
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - Task Row

struct SystemTaskRow: View {
    let icon: String
    let name: String
    let detail: String
    let progress: Double
    let color: Color
    
    var body: some View {
        HStack(spacing: 10) {
            // Icon
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(color)
                .frame(width: 16)
            
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(color)
                }
                
                Text(detail)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - System Activity Panel

struct SystemActivityPanel: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("SYSTEM ACTIVITY")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .tracking(1)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)
            
            // Sparkline charts
            HStack(spacing: 20) {
                SparklineCard(
                    title: "Messages",
                    value: "1,847",
                    unit: "/min",
                    data: Array(repeating: CGFloat.random(in: 0.3...1.0), count: 20),
                    color: .cyan
                )
                
                SparklineCard(
                    title: "Tokens",
                    value: "2.4M",
                    unit: "",
                    data: Array(repeating: CGFloat.random(in: 0.4...1.0), count: 20),
                    color: .purple
                )
                
                SparklineCard(
                    title: "Cost",
                    value: "$0.87",
                    unit: "/min",
                    data: Array(repeating: CGFloat.random(in: 0.2...0.8), count: 20),
                    color: .green
                )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Success Rate")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text("98.6%")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.green)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - Sparkline Card

struct SparklineCard: View {
    let title: String
    let value: String
    let unit: String
    let data: [CGFloat]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
            
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                
                Text(unit)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Sparkline
            Sparkline(data: data, color: color)
                .frame(height: 24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Sparkline

struct Sparkline: View {
    let data: [CGFloat]
    let color: Color
    
    var body: some View {
        GeometryReader { geo in
            Path { path in
                guard data.count > 1 else { return }
                
                let stepX = geo.size.width / CGFloat(data.count - 1)
                let maxY = data.max() ?? 1
                let minY = data.min() ?? 0
                let range = maxY - minY
                
                for (index, value) in data.enumerated() {
                    let x = CGFloat(index) * stepX
                    let normalizedY = range > 0 ? (value - minY) / range : 0.5
                    let y = geo.size.height * (1 - normalizedY)
                    
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(
                color,
                style: StrokeStyle(
                    lineWidth: 1.5,
                    lineCap: .round,
                    lineJoin: .round,
                    miterLimit: 10,
                    dash: [],
                    dashPhase: 0
                )
            )
            .overlay(
                // Gradient fill under the line
                Path { path in
                    guard data.count > 1 else { return }
                    
                    let stepX = geo.size.width / CGFloat(data.count - 1)
                    let maxY = data.max() ?? 1
                    let minY = data.min() ?? 0
                    let range = maxY - minY
                    
                    path.move(to: CGPoint(x: 0, y: geo.size.height))
                    
                    for (index, value) in data.enumerated() {
                        let x = CGFloat(index) * stepX
                        let normalizedY = range > 0 ? (value - minY) / range : 0.5
                        let y = geo.size.height * (1 - normalizedY)
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                    
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.3), color.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            )
        }
    }
}

// MARK: - Recent Events Panel

struct RecentEventsPanel: View {
    @EnvironmentObject var appState: AppState
    let onViewAll: (() -> Void)?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("RECENT EVENTS")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .tracking(1)
                
                Spacer()
                
                Button(action: { onViewAll?() }) {
                    Text("View All")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.cyan)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)
            
            // Events list
            VStack(spacing: 8) {
                EventRow(
                    icon: "person.badge.plus",
                    text: "New agent \"Hypatia\" created",
                    time: "2m ago",
                    color: Color.cyan
                )
                
                EventRow(
                    icon: "checkmark.circle",
                    text: "Debate \"Elon Mars Colony\" resolved",
                    time: "5m ago",
                    color: Color.green
                )
                
                EventRow(
                    icon: "archivebox",
                    text: "Memory archived: 1.2K insights",
                    time: "8m ago",
                    color: Color.blue
                )
                
                EventRow(
                    icon: "star.fill",
                    text: "New constellation node activated",
                    time: "10m ago",
                    color: Color.purple
                )
                
                EventRow(
                    icon: "server.rack",
                    text: "System backup completed",
                    time: "15m ago",
                    color: Color.orange
                )
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - Event Row

struct EventRow: View {
    let icon: String
    let text: String
    let time: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(color)
                .frame(width: 16)
            
            Text(text)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
            
            Spacer()
            
            Text(time)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.4))
        }
    }
}

// MARK: - Constellation Legend Panel

struct ConstellationLegendPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Text("CONSTELLATION LEGEND")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .tracking(1)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 10)
            
            // Legend items - matching reference exactly
            VStack(spacing: 6) {
                LegendItem(symbol: "●", label: "Active Agent", color: .blue)
                LegendItem(symbol: "◆", label: "Debate Participant", color: .orange)
                LegendItem(symbol: "▲", label: "Task Execution", color: .yellow)
                LegendItem(symbol: "■", label: "Knowledge Node", color: .purple)
                LegendItem(symbol: "◉", label: "System Core", color: .cyan)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - Legend Item

struct LegendItem: View {
    let symbol: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 8) {
            Text(symbol)
                .font(.system(size: 10))
                .foregroundColor(color)
                .frame(width: 12)
            
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.7))
            
            Spacer()
        }
    }
}

// MARK: - Preview

#Preview("System Metrics Panel") {
    ZStack {
        Color.black.ignoresSafeArea()
        
        SystemMetricsPanel(onViewAllTasks: nil, onViewAllEvents: nil)
            .padding(40)
            .environmentObject(AppState())
    }
    .frame(width: 1200, height: 300)
}
