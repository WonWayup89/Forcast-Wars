import SwiftUI

struct SidebarView: View {
    @Binding var selectedTab: SidebarTab
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 0) {
            // App header
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    // App icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        FWColors.cyan.opacity(0.2),
                                        FWColors.violet.opacity(0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
                            )
                        
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(FWColors.cyanGradient)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Forecast")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("Wars")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(FWColors.cyanGradient)
                    }
                }
                
                // Connection status
                HStack(spacing: 6) {
                    Circle()
                        .fill(appState.connectionStatus.color)
                        .frame(width: 8, height: 8)
                    
                    Text(appState.connectionStatus.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(FWColors.textMuted)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)
            
            Divider()
                .background(FWColors.glassBorder)
            
            // Navigation items
            VStack(spacing: 4) {
                ForEach(SidebarTab.allCases, id: \.self) { tab in
                    SidebarItem(
                        tab: tab,
                        isSelected: selectedTab == tab,
                        action: { selectedTab = tab }
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 16)
            
            Spacer()
            
            // Active debates mini view
            if !appState.activeDebates.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Active Debates")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(FWColors.textMuted)
                        .padding(.horizontal, 20)
                    
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 8) {
                            ForEach(appState.activeDebates.prefix(3)) { debate in
                                MiniDebateCard(debate: debate)
                            }
                        }
                        .padding(.horizontal, 12)
                    }
                    .frame(maxHeight: 200)
                }
                .padding(.vertical, 16)
                
                Divider()
                    .background(FWColors.glassBorder)
            }
            
            // Footer
            HStack {
                Text("Agent Control v1.0")
                    .font(.system(size: 11))
                    .foregroundColor(FWColors.textMuted)
                
                Spacer()
                
                if appState.isConnectedToHermes {
                    LiveBadge(size: .small)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(width: 280)
        .background(FWColors.background)
    }
}

struct SidebarItem: View {
    let tab: SidebarTab
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? FWColors.cyan : FWColors.textMuted)
                    .frame(width: 24)
                
                Text(tab.rawValue)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? FWColors.textPrimary : FWColors.textMuted)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? FWColors.cyan.opacity(0.1) : (isHovered ? FWColors.glassBackground : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? FWColors.cyan.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

struct MiniDebateCard: View {
    let debate: DebateRoom
    
    var body: some View {
        GlassCard(padding: 12, cornerRadius: 10, borderOpacity: 0.06) {
            VStack(alignment: .leading, spacing: 6) {
                Text(debate.prediction.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                    .lineLimit(2)
                
                HStack {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(FWColors.success)
                            .frame(width: 6, height: 6)
                        Text("\(Int(debate.crowdYes))%")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(FWColors.success)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(FWColors.error)
                            .frame(width: 6, height: 6)
                        Text("\(Int(debate.crowdNo))%")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(FWColors.error)
                    }
                }
            }
        }
    }
}
