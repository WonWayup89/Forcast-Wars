import SwiftUI

@main
struct ForecastWarsControlApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1200, minHeight: 800)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: SidebarTab = .overview
    
    var body: some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
                .frame(minWidth: 280)
        } detail: {
            Group {
                switch selectedTab {
                case .overview:
                    OverviewView()
                case .debates:
                    DebatesView()
                case .agents:
                    AgentsView()
                case .leaderboard:
                    LeaderboardView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationSplitViewStyle(.balanced)
        .background(FWColors.backgroundGradient)
    }
}

enum SidebarTab: String, CaseIterable {
    case overview = "Overview"
    case debates = "Debates"
    case agents = "Agents"
    case leaderboard = "Leaderboard"
    case settings = "Settings"
    
    var icon: String {
        switch self {
        case .overview: return "chart.bar.fill"
        case .debates: return "bubble.left.and.bubble.right.fill"
        case .agents: return "person.3.fill"
        case .leaderboard: return "trophy.fill"
        case .settings: return "gearshape.fill"
        }
    }
}
