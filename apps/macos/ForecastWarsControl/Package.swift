// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ForecastWarsControl",
    platforms: [.macOS(.v14)],
    products: [
        .executable(
            name: "ForecastWarsControl",
            targets: ["ForecastWarsControl"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "ForecastWarsControl",
            path: ".",
            exclude: ["Resources", "PreviewContent", "Package.swift", "Tests"]
        ),
        .testTarget(
            name: "ForecastWarsControlTests",
            dependencies: ["ForecastWarsControl"],
            path: "Tests/ForecastWarsControlTests"
        ),
    ]
)
