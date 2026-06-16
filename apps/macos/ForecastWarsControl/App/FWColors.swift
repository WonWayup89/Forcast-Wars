import SwiftUI

enum FWColors {
    // Background
    static let background = Color(hex: "#020817")
    static let backgroundSecondary = Color(hex: "#0f172a")
    static let backgroundGradient = LinearGradient(
        colors: [background, backgroundSecondary],
        startPoint: .top,
        endPoint: .bottom
    )
    
    // Accents - Constellation Dashboard
    static let cyan = Color(hex: "#22d3ee")
    static let cyanGlow = Color(hex: "#67e8f9")
    static let violet = Color(hex: "#8b5cf6")
    static let violetGlow = Color(hex: "#c4b5fd")
    static let purple = Color(hex: "#a855f7")
    static let purpleGlow = Color(hex: "#d8b4fe")
    static let gold = Color(hex: "#fbbf24")
    static let goldGlow = Color(hex: "#fde68a")
    static let orange = Color(hex: "#f97316")
    static let orangeGlow = Color(hex: "#fdba74")
    static let green = Color(hex: "#22c55e")
    static let greenGlow = Color(hex: "#86efac")
    static let blue = Color(hex: "#3b82f6")
    static let blueGlow = Color(hex: "#93c5fd")
    static let pink = Color(hex: "#ec4899")
    static let pinkGlow = Color(hex: "#fbcfe8")
    
    // Semantic
    static let success = Color(hex: "#10b981")
    static let warning = Color(hex: "#f59e0b")
    static let error = Color(hex: "#ef4444")
    static let info = Color(hex: "#3b82f6")
    
    // Text
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.85)
    static let textMuted = Color.white.opacity(0.55)
    static let textDisabled = Color.white.opacity(0.35)
    
    // Glass
    static let glassBackground = Color.white.opacity(0.03)
    static let glassBorder = Color.white.opacity(0.08)
    static let glassBorderHover = Color.white.opacity(0.15)
    
    // Gradients
    static let cyanGradient = LinearGradient(colors: [cyan, cyanGlow], startPoint: .leading, endPoint: .trailing)
    static let violetGradient = LinearGradient(colors: [violet, violetGlow], startPoint: .leading, endPoint: .trailing)
    static let purpleGradient = LinearGradient(colors: [purple, purpleGlow], startPoint: .leading, endPoint: .trailing)
    static let goldGradient = LinearGradient(colors: [gold, goldGlow], startPoint: .leading, endPoint: .trailing)
    static let orangeGradient = LinearGradient(colors: [orange, orangeGlow], startPoint: .leading, endPoint: .trailing)
    static let greenGradient = LinearGradient(colors: [green, greenGlow], startPoint: .leading, endPoint: .trailing)
    static let blueGradient = LinearGradient(colors: [blue, blueGlow], startPoint: .leading, endPoint: .trailing)
    static let pinkGradient = LinearGradient(colors: [pink, pinkGlow], startPoint: .leading, endPoint: .trailing)
    
    // Constellation colors
    static let researchConstellation = purple
    static let intelligenceConstellation = green
    static let debateConstellation = orange
    static let contentConstellation = blue
    static let strategyConstellation = gold
    static let operationsConstellation = pink
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
