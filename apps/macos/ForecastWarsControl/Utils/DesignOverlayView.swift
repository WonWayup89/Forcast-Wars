import SwiftUI

// MARK: - Design Overlay Comparison Tool
// Use this to achieve pixel-perfect UI matching with your mockup

struct DesignOverlayView<Content: View>: View {
    let content: Content
    let overlayImage: NSImage?
    
    @State private var overlayOpacity: Double = 0.5
    @State private var isLocked: Bool = false
    @State private var showGrid: Bool = false
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var blendMode: BlendMode = .normal
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Actual UI content
                content
                    .scaleEffect(scale)
                    .offset(offset)
                
                // Reference image overlay
                if let image = overlayImage {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .opacity(overlayOpacity)
                        .blendMode(blendMode)
                        .scaleEffect(scale)
                        .offset(offset)
                        .allowsHitTesting(false)
                }
                
                // Alignment grid (optional)
                if showGrid {
                    AlignmentGrid()
                        .opacity(0.3)
                        .allowsHitTesting(false)
                }
                
                // Control panel
                VStack {
                    Spacer()
                    
                    HStack(spacing: 16) {
                        // Opacity slider
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Overlay Opacity")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white)
                            Slider(value: $overlayOpacity, in: 0...1)
                                .frame(width: 120)
                        }
                        
                        Divider()
                            .background(Color.white.opacity(0.3))
                        
                        // Blend mode toggle
                        Button(action: { toggleBlendMode() }) {
                            Image(systemName: blendMode == .normal ? "eye" : "eye.slash")
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.white)
                        
                        // Grid toggle
                        Button(action: { showGrid.toggle() }) {
                            Image(systemName: showGrid ? "grid" : "grid.circle")
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(showGrid ? .cyan : .white)
                        
                        Divider()
                            .background(Color.white.opacity(0.3))
                        
                        // Reset button
                        Button(action: { resetTransform() }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.white)
                        
                        // Lock toggle
                        Button(action: { isLocked.toggle() }) {
                            Image(systemName: isLocked ? "lock.fill" : "lock.open")
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(isLocked ? .orange : .white)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.7))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            )
                    )
                    .padding(.bottom, 20)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        if !isLocked {
                            scale = value
                        }
                    }
            )
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if !isLocked {
                            offset = value.translation
                        }
                    }
            )
        }
    }
    
    private func toggleBlendMode() {
        blendMode = blendMode == .normal ? .difference : .normal
    }
    
    private func resetTransform() {
        scale = 1.0
        offset = .zero
    }
}

// MARK: - Alignment Grid

struct AlignmentGrid: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Vertical lines
                ForEach(0..<20) { i in
                    let x = CGFloat(i) * geo.size.width / 20
                    Path { path in
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: geo.size.height))
                    }
                    .stroke(Color.cyan.opacity(0.5), lineWidth: 0.5)
                }
                
                // Horizontal lines
                ForEach(0..<20) { i in
                    let y = CGFloat(i) * geo.size.height / 20
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                    .stroke(Color.cyan.opacity(0.5), lineWidth: 0.5)
                }
                
                // Center crosshair
                Crosshair()
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }
}

struct Crosshair: View {
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.red, lineWidth: 2)
                .frame(width: 40, height: 40)
            
            Path { path in
                path.move(to: CGPoint(x: -30, y: 0))
                path.addLine(to: CGPoint(x: 30, y: 0))
                path.move(to: CGPoint(x: 0, y: -30))
                path.addLine(to: CGPoint(x: 0, y: 30))
            }
            .stroke(Color.red, lineWidth: 1)
        }
    }
}

// MARK: - Usage Example

struct DesignOverlayExample: View {
    var body: some View {
        // Load your mockup image
        let mockupImage = NSImage(contentsOfFile: "/path/to/your/mockup.png")
        
        DesignOverlayView(
            content: YourActualView(),
            overlayImage: mockupImage
        )
    }
}

// Replace YourActualView with your actual view hierarchy
struct YourActualView: View {
    var body: some View {
        Text("Your UI Here")
            .foregroundColor(.white)
    }
}

// MARK: - Measurement Tool

struct MeasurementTool: View {
    @State private var startPoint: CGPoint?
    @State private var endPoint: CGPoint?
    @State private var isMeasuring = false
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.clear
                
                if let start = startPoint, let end = endPoint {
                    // Measurement line
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: end)
                    }
                    .stroke(Color.yellow, lineWidth: 2)
                    
                    // Distance label
                    let distance = hypot(end.x - start.x, end.y - start.y)
                    let midX = (start.x + end.x) / 2
                    let midY = (start.y + end.y) / 2
                    
                    Text("\(Int(distance))pt")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.yellow)
                        .position(x: midX, y: midY - 15)
                        .padding(4)
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isMeasuring {
                            startPoint = value.startLocation
                            isMeasuring = true
                        }
                        endPoint = value.location
                    }
                    .onEnded { _ in
                        isMeasuring = false
                    }
            )
        }
    }
}
