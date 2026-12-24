// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "comenu",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(name: "comenu", path: "Sources/comenu"),
        .testTarget(name: "comenuTests", dependencies: ["comenu"], path: "Tests/comenuTests"),
    ]
)
