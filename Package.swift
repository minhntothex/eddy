// swift-tools-version:5.10
// 5.10 keeps the Swift 5 language mode: AppKit callbacks are simpler without Swift 6 strict concurrency.
import PackageDescription

let package = Package(
    name: "Eddy",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Eddy"),
        .testTarget(name: "EddyTests", dependencies: ["Eddy"]),
    ]
)
