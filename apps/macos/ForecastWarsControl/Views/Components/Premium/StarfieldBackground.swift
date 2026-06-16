import SwiftUI

// MARK: - Star

struct Star: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var twinkleSpeed: Double
    var depth: Double // 0.0 = far, 1.0 = close
    var color: Color
}

// MARK: - Starfield Background

struct StarfieldBackground: View {
    @State private var stars: [Star] = []
    @State private var shootingStars: [ShootingStar] = []
    @State private var mousePosition: CGPoint = .zero
    @State private var time: Double = 0
    
    let starCount: Int
    let enableParallax: Bool
    let enableTwinkle: Bool
    let enableShootingStars: Bool
    
    init(
        starCount: Int = 200,
        enableParallax: Bool = true,
        enableTwinkle: Bool = true,
        enableShootingStars: Bool = true
    ) {
        self.starCount = starCount
        self.enableParallax = enableParallax
        self.enableTwinkle = enableTwinkle
        self.enableShootingStars = enableShootingStars
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Deep space gradient background
                RadialGradient(
                    colors: [
                        Color(hex: "#0a0f1c"),
                        Color(hex: "#020817"),
                        Color(hex: "#01040a")
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: max(geometry.size.width, geometry.size.height) * 0.8
                )
                .ignoresSafeArea()
                
                // Subtle nebula effects
                NebulaEffect()
                    .opacity(0.3)
                
                // Stars layer with parallax
                Canvas { context, size in
                    // Configure high quality rendering
                    context.addFilter(.luminanceToAlpha)
                    
                    for star in stars {
                        // Apply parallax based on mouse position and depth
                        var parallaxX: CGFloat = 0
                        var parallaxY: CGFloat = 0
                        
                        if enableParallax {
                            let parallaxStrength = star.depth * 20
                            parallaxX = (mousePosition.x - size.width / 2) / size.width * parallaxStrength
                            parallaxY = (mousePosition.y - size.height / 2) / size.height * parallaxStrength
                        }
                        
                        let x = star.x + parallaxX
                        let y = star.y + parallaxY
                        
                        // Calculate twinkle opacity
                        var starOpacity = star.opacity
                        if enableTwinkle {
                            let twinkle = sin(time * star.twinkleSpeed + Double(star.id.hashValue) / 1000) * 0.5 + 0.5
                            starOpacity = star.opacity * (0.3 + twinkle * 0.7)
                        }
                        
                        // Draw star with glow for larger stars
                        let rect = CGRect(
                            x: x - star.size / 2,
                            y: y - star.size / 2,
                            width: max(star.size, 1.0),
                            height: max(star.size, 1.0)
                        )
                        
                        if star.size > 1.5 {
                            // Larger stars get a glow effect - use radial gradient for smoother glow
                            let glowRect = rect.insetBy(dx: -star.size * 1.5, dy: -star.size * 1.5)
                            let glowPath = Path(ellipseIn: glowRect)
                            context.fill(
                                glowPath,
                                with: .color(star.color.opacity(starOpacity * 0.25))
                            )
                        }
                        
                        // Use high precision star rendering
                        let starPath = Path(ellipseIn: rect)
                        context.fill(
                            starPath,
                            with: .color(star.color.opacity(starOpacity))
                        )
                    }
                    
                    // Draw shooting stars with high quality line rendering
                    for shootingStar in shootingStars {
                        // Calculate tail position
                        let tailX = shootingStar.x - shootingStar.length * cos(shootingStar.angle)
                        let tailY = shootingStar.y - shootingStar.length * sin(shootingStar.angle)
                        
                        // Create smooth gradient path for shooting star
                        let path = Path { path in
                            path.move(to: CGPoint(x: tailX, y: tailY))
                            path.addLine(to: CGPoint(x: shootingStar.x, y: shootingStar.y))
                        }
                        
                        // Use high quality stroke with round caps for smooth line ends
                        context.stroke(
                            path,
                            with: .color(.white.opacity(shootingStar.opacity)),
                            lineWidth: max(shootingStar.width, 1.0)
                        )
                        
                        // Head glow
                        let headRect = CGRect(
                            x: shootingStar.x - 3,
                            y: shootingStar.y - 3,
                            width: 6,
                            height: 6
                        )
                        context.fill(
                            Path(ellipseIn: headRect),
                            with: .color(.white.opacity(shootingStar.opacity))
                        )
                    }
                }
                .onAppear {
                    generateStars(in: geometry.size)
                    startAnimation()
                    if enableShootingStars {
                        startShootingStars()
                    }
                }
                .onChange(of: geometry.size) { newSize in
                    generateStars(in: newSize)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        if enableParallax {
                            mousePosition = value.location
                        }
                    }
            )
        }
    }
    
    private func generateStars(in size: CGSize) {
        stars = (0..<starCount).map { _ in
            let depth = Double.random(in: 0...1)
            let baseSize = 0.5 + depth * 2.5 // 0.5 to 3.0
            
            return Star(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height),
                size: baseSize,
                opacity: Double.random(in: 0.4...1.0),
                twinkleSpeed: Double.random(in: 0.5...3.0),
                depth: depth,
                color: starColor(for: depth)
            )
        }
    }
    
    private func starColor(for depth: Double) -> Color {
        // Deeper stars (farther) are cooler/bluer
        // Closer stars are warmer/whiter
        let colors: [Color] = [
            Color(hex: "#a8d8ff"), // Cool blue
            Color(hex: "#d4e8ff"), // Light blue
            Color(hex: "#ffffff"), // White
            Color(hex: "#fff8e1"), // Warm white
        ]
        let index = min(Int(depth * Double(colors.count)), colors.count - 1)
        return colors[index]
    }
    
    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            withAnimation(.linear(duration: 0.016)) {
                time += 0.016
            }
        }
    }
    
    private func startShootingStars() {
        // Spawn a shooting star every 3-8 seconds
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if Double.random(in: 0...1) < 0.15 { // 15% chance per second
                spawnShootingStar()
            }
        }
    }
    
    private func spawnShootingStar() {
        let screenWidth = NSScreen.main?.frame.width ?? 1920
        let screenHeight = NSScreen.main?.frame.height ?? 1080
        
        let angle = Double.random(in: -.pi/6 ... .pi/6) // Mostly horizontal
        let startX = CGFloat.random(in: 0...screenWidth)
        let startY = CGFloat.random(in: 0...screenHeight * 0.5) // Upper half
        
        var shootingStar = ShootingStar(
            x: startX,
            y: startY,
            angle: angle,
            speed: CGFloat.random(in: 800...1200),
            length: CGFloat.random(in: 60...150),
            width: CGFloat.random(in: 1...2.5),
            opacity: 1.0,
            life: 1.0
        )
        
        shootingStars.append(shootingStar)
        
        // Animate shooting star
        withAnimation(.linear(duration: 1.5)) {
            shootingStars.removeAll { $0.id == shootingStar.id }
        }
    }
}

// MARK: - Shooting Star

struct ShootingStar: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var angle: Double
    var speed: CGFloat
    var length: CGFloat
    var width: CGFloat
    var opacity: Double
    var life: Double
}

// MARK: - Nebula Effect

struct NebulaEffect: View {
    @State private var phase: Double = 0
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05)) { _ in
            Canvas { context, size in
                // Draw multiple nebula blobs
                let blobs = [
                    (x: size.width * 0.3, y: size.height * 0.3, color: Color.cyan),
                    (x: size.width * 0.7, y: size.height * 0.6, color: Color.purple),
                    (x: size.width * 0.5, y: size.height * 0.8, color: Color.blue.opacity(0.5))
                ]
                
                for (i, blob) in blobs.enumerated() {
                    let offset = phase + Double(i) * 2
                    let x = blob.x + sin(offset) * 50
                    let y = blob.y + cos(offset * 0.7) * 30
                    
                    let rect = CGRect(
                        x: x - 200,
                        y: y - 200,
                        width: 400,
                        height: 400
                    )
                    
                    let path = Path(ellipseIn: rect)
                    context.fill(
                        path,
                        with: .color(blob.color.opacity(0.08))
                    )
                }
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                phase = 2 * .pi
            }
        }
    }
}

// MARK: - Preview

#Preview {
    StarfieldBackground()
        .frame(width: 1200, height: 800)
}
