import SwiftUI

// MARK: - Pixel Perfect UI Implementation Guide
// Follow this workflow to achieve exact mockup matching

struct PixelPerfectWorkflow {
    
    // MARK: - Step 1: Setup Overlay Comparison
    
    static func createOverlayComparison(
        mockupPath: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        let image = NSImage(contentsOfFile: mockupPath)
        return DesignOverlayView(content: content(), overlayImage: image)
    }
    
    // MARK: - Step 2: Measurement Checklist
    
    static let measurementChecklist = [
        "Load mockup image into overlay view",
        "Set opacity to 0.5 to see both layers",
        "Align scale and position with pinch/drag",
        "Toggle to 'Difference' blend mode to spot mismatches",
        "Enable grid for alignment reference",
        "Measure each element: x, y, width, height",
        "Extract exact hex colors from mockup",
        "Verify font sizes, weights, and families",
        "Check shadow/glow radius and opacity",
        "Validate spacing between elements"
    ]
    
    // MARK: - Step 3: Common Measurements to Extract
    
    struct CommonMeasurements {
        // Window/Container
        var windowWidth: CGFloat = 1440
        var windowHeight: CGFloat = 900
        
        // Sidebar
        var sidebarWidth: CGFloat = 200
        var sidebarItemHeight: CGFloat = 44
        var sidebarPadding: CGFloat = 12
        
        // Cards
        var cardCornerRadius: CGFloat = 16
        var cardPadding: CGFloat = 16
        var cardGap: CGFloat = 16
        
        // Typography
        var headerFontSize: CGFloat = 24
        var titleFontSize: CGFloat = 16
        var bodyFontSize: CGFloat = 14
        var captionFontSize: CGFloat = 11
        
        // Icons
        var iconSize: CGFloat = 20
        var smallIconSize: CGFloat = 14
        
        // Colors (extract these from your mockup)
        var backgroundColor: String = "#0A0F1C"
        var primaryColor: String = "#22D3EE"
        var secondaryColor: String = "#8B5CF6"
    }
    
    // MARK: - Step 4: Extraction Template
    
    static func generateExtractionTemplate() -> String {
        return """
        # Pixel-Perfect Extraction Template
        
        ## Global Measurements
        - Screen: _____ × _____
        - Background: #______
        - Primary: #______
        - Secondary: #______
        
        ## Element 1: [Name]
        - X: ______ from left / ______ from center
        - Y: ______ from top / ______ from center
        - Width: ______
        - Height: ______
        - Background: #______
        - Border: ______ width, #______ color
        - Corner Radius: ______
        - Shadow: ______ radius, ______ opacity
        
        ## Element 2: [Name]
        [Repeat for each element]
        
        ## Typography Scale
        - H1: ______pt, ______ weight
        - H2: ______pt, ______ weight
        - Body: ______pt, ______ weight
        - Caption: ______pt, ______ weight
        
        ## Spacing System
        - XS: ______
        - SM: ______
        - MD: ______
        - LG: ______
        - XL: ______
        """
    }
}

// MARK: - Pixel Perfect Mode Toggle

struct PixelPerfectMode<Content: View>: View {
    @Binding var isEnabled: Bool
    let mockupImage: NSImage?
    let content: Content
    
    var body: some View {
        ZStack {
            content
            
            if isEnabled, let image = mockupImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .opacity(0.4)
                    .blendMode(.normal)
                    .allowsHitTesting(false)
            }
        }
        .overlay(
            // Measurement overlay
            isEnabled ? MeasurementOverlay() : nil
        )
    }
}

struct MeasurementOverlay: View {
    @State private var measurements: [Measurement] = []
    @State private var currentStart: CGPoint?
    @State private var currentEnd: CGPoint?
    
    struct Measurement: Identifiable {
        let id = UUID()
        let start: CGPoint
        let end: CGPoint
        let distance: CGFloat
    }
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Draw all saved measurements
                ForEach(measurements) { measurement in
                    MeasurementLine(start: measurement.start, end: measurement.end, distance: measurement.distance)
                }
                
                // Draw current measurement
                if let start = currentStart, let end = currentEnd {
                    MeasurementLine(start: start, end: end, distance: hypot(end.x - start.x, end.y - start.y))
                }
                
                // Instructions
                VStack {
                    Text("Drag to measure • Double-tap to clear")
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(8)
                    Spacer()
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if currentStart == nil {
                            currentStart = value.location
                        }
                        currentEnd = value.location
                    }
                    .onEnded { _ in
                        if let start = currentStart, let end = currentEnd {
                            let distance = hypot(end.x - start.x, end.y - start.y)
                            measurements.append(Measurement(start: start, end: end, distance: distance))
                        }
                        currentStart = nil
                        currentEnd = nil
                    }
            )
            .onTapGesture(count: 2) {
                measurements.removeAll()
            }
        }
    }
}

struct MeasurementLine: View {
    let start: CGPoint
    let end: CGPoint
    let distance: CGFloat
    
    var body: some View {
        ZStack {
            // Line
            Path { path in
                path.move(to: start)
                path.addLine(to: end)
            }
            .stroke(Color.yellow, lineWidth: 2)
            
            // Start point
            Circle()
                .fill(Color.yellow)
                .frame(width: 6, height: 6)
                .position(start)
            
            // End point
            Circle()
                .fill(Color.yellow)
                .frame(width: 6, height: 6)
                .position(end)
            
            // Distance label
            let midX = (start.x + end.x) / 2
            let midY = (start.y + end.y) / 2
            
            Text("\(Int(distance))pt")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.black)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.yellow)
                .cornerRadius(4)
                .position(x: midX, y: midY - 15)
        }
    }
}

// MARK: - Integration Example

/*
 USAGE IN YOUR DASHBOARD:
 
 1. Add the overlay to your preview or debug build:
 
 struct AgentConstellationDashboardPremium: View {
     @State private var showPixelPerfect = false
     let mockupPath = "/Users/purduelaw/Desktop/mockup.png"
     
     var body: some View {
         PixelPerfectMode(
             isEnabled: $showPixelPerfect,
             mockupImage: NSImage(contentsOfFile: mockupPath),
             content: dashboardContent
         )
         .overlay(
             // Pixel perfect toggle
             VStack {
                 HStack {
                     Spacer()
                     Toggle("Pixel Perfect", isOn: $showPixelPerfect)
                         .toggleStyle(.switch)
                         .padding()
                         .background(Color.black.opacity(0.7))
                         .cornerRadius(8)
                 }
                 Spacer()
             }
         )
     }
     
     var dashboardContent: some View {
         // Your actual dashboard UI here
         ZStack {
             StarfieldBackground()
             // ... rest of UI
         }
     }
 }
 
 2. Run the app with the overlay enabled
 
 3. Adjust opacity to 0.5 and align the layers
 
 4. Use measurement tool (drag to measure)
 
 5. Extract exact values and update code
 
 6. Disable overlay when done
 */
