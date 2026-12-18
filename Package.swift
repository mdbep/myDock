// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "myDock",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "myDock",
            path: "Sources/myDock",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
