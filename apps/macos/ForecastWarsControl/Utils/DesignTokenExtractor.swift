import SwiftUI
import Cocoa

// MARK: - Design Token Extractor
// Extracts exact colors, measurements, and positions from PNG mockups

class DesignTokenExtractor {
    
    // MARK: - Load and Analyze Image
    
    static func analyzeImage(at path: String) -> DesignAnalysis? {
        guard let image = NSImage(contentsOfFile: path),
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        
        let width = cgImage.width
        let height = cgImage.height
        
        // Create bitmap context
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let data = context.data?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Extract dominant colors
        var colorMap: [String: Int] = [:]
        var edgePoints: [CGPoint] = []
        
        for y in stride(from: 0, to: height, by: 4) {
            for x in stride(from: 0, to: width, by: 4) {
                let offset = (y * width + x) * 4
                let r = data[offset]
                let g = data[offset + 1]
                let b = data[offset + 2]
                let a = data[offset + 3]
                
                if a > 100 { // Skip transparent pixels
                    let colorKey = String(format: "#%02X%02X%02X", r, g, b)
                    colorMap[colorKey, default: 0] += 1
                }
                
                // Detect edges (simple gradient detection)
                if x > 0 && y > 0 {
                    let prevOffset = ((y - 1) * width + (x - 1)) * 4
                    let prevR = data[prevOffset]
                    let prevG = data[prevOffset + 1]
                    let prevB = data[prevOffset + 2]
                    
                    let diff = abs(Int(r) - Int(prevR)) + abs(Int(g) - Int(prevG)) + abs(Int(b) - Int(prevB))
                    if diff > 60 {
                        edgePoints.append(CGPoint(x: x, y: height - y))
                    }
                }
            }
        }
        
        // Sort colors by frequency
        let dominantColors = colorMap
            .sorted { $0.value > $1.value }
            .prefix(20)
            .map { (hex: $0.key, count: $0.value) }
        
        // Detect potential UI elements (clusters of edges)
        let uiElements = detectUIElements(from: edgePoints)
        
        return DesignAnalysis(
            width: width,
            height: height,
            dominantColors: dominantColors,
            uiElements: uiElements,
            edgePoints: edgePoints
        )
    }
    
    // MARK: - UI Element Detection
    
    private static func detectUIElements(from points: [CGPoint]) -> [UIElement] {
        // Simple clustering algorithm
        var clusters: [[CGPoint]] = []
        let clusterDistance: CGFloat = 50
        
        for point in points {
            var foundCluster = false
            for (index, cluster) in clusters.enumerated() {
                for clusterPoint in cluster {
                    let distance = hypot(point.x - clusterPoint.x, point.y - clusterPoint.y)
                    if distance < clusterDistance {
                        clusters[index].append(point)
                        foundCluster = true
                        break
                    }
                }
                if foundCluster { break }
            }
            
            if !foundCluster {
                clusters.append([point])
            }
        }
        
        // Convert clusters to UI elements
        return clusters
            .filter { $0.count > 20 } // Filter out noise
            .map { points in
                let minX = points.min { $0.x < $1.x }?.x ?? 0
                let maxX = points.max { $0.x > $1.x }?.x ?? 0
                let minY = points.min { $0.y < $1.y }?.y ?? 0
                let maxY = points.max { $0.y > $1.y }?.y ?? 0
                
                return UIElement(
                    x: minX,
                    y: minY,
                    width: maxX - minX,
                    height: maxY - minY,
                    pointCount: points.count
                )
            }
            .sorted { $0.width * $0.height > $1.width * $1.height }
    }
    
    // MARK: - Generate SwiftUI Code
    
    static func generateSwiftUIColor(_ hex: String) -> String {
        return "Color(hex: \"\(hex)\")"
    }
    
    static func generateFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> String {
        return """
            .frame(width: \(Int(width)), height: \(Int(height)))
            .position(x: \(Int(x)), y: \(Int(y)))
        """
    }
    
    // MARK: - Export Report
    
    static func generateReport(_ analysis: DesignAnalysis) -> String {
        var report = """
        # Design Token Extraction Report
        
        ## Image Dimensions
        - Width: \(analysis.width)px
        - Height: \(analysis.height)px
        
        ## Dominant Colors (Top 10)
        
        """
        
        for (index, color) in analysis.dominantColors.prefix(10).enumerated() {
            let swiftUIColor = generateSwiftUIColor(color.hex)
            report += "\(index + 1). \(color.hex) - \(color.count) pixels\n"
            report += "   SwiftUI: `\(swiftUIColor)`\n\n"
        }
        
        report += """
        ## Detected UI Elements (\(analysis.uiElements.count))
        
        """
        
        for (index, element) in analysis.uiElements.prefix(10).enumerated() {
            report += """
        ### Element \(index + 1)
        - Position: (\(Int(element.x)), \(Int(element.y)))
        - Size: \(Int(element.width)) × \(Int(element.height))
        - SwiftUI:
        ```swift
        .frame(width: \(Int(element.width)), height: \(Int(element.height)))
        .position(x: \(Int(element.x + element.width/2)), y: \(Int(element.y + element.height/2)))
        ```
        
        """
        }
        
        return report
    }
}

// MARK: - Data Models

struct DesignAnalysis {
    let width: Int
    let height: Int
    let dominantColors: [(hex: String, count: Int)]
    let uiElements: [UIElement]
    let edgePoints: [CGPoint]
}

struct UIElement {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
    let pointCount: Int
}

// MARK: - SwiftUI View for Extraction

struct DesignTokenExtractorView: View {
    let imagePath: String
    @State private var analysis: DesignAnalysis?
    @State private var isAnalyzing = false
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Design Token Extractor")
                .font(.system(size: 16, weight: .bold))
            
            if isAnalyzing {
                ProgressView("Analyzing image...")
            } else if let analysis = analysis {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Image: \(analysis.width)×\(analysis.height)")
                            .font(.system(size: 12))
                        
                        Text("Colors Found: \(analysis.dominantColors.count)")
                            .font(.system(size: 12))
                        
                        Text("UI Elements Detected: \(analysis.uiElements.count)")
                            .font(.system(size: 12))
                        
                        Divider()
                        
                        Text("Top Colors:")
                            .font(.system(size: 12, weight: .bold))
                        
                        ForEach(analysis.dominantColors.prefix(5).indices, id: \.self) { index in
                            let color = analysis.dominantColors[index]
                            HStack {
                                Circle()
                                    .fill(Color(hex: color.hex))
                                    .frame(width: 20, height: 20)
                                Text(color.hex)
                                    .font(.system(size: 11, design: .monospaced))
                                Text("(\(color.count)px)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        Button("Copy Full Report") {
                            let report = DesignTokenExtractor.generateReport(analysis)
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(report, forType: .string)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            } else {
                Button("Analyze Image") {
                    isAnalyzing = true
                    DispatchQueue.global(qos: .userInitiated).async {
                        let result = DesignTokenExtractor.analyzeImage(at: imagePath)
                        DispatchQueue.main.async {
                            analysis = result
                            isAnalyzing = false
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 300)
    }
}
