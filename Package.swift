// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "dgtodo",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "dgtodo", targets: ["dgtodo"])
    ],
    targets: [
        .executableTarget(name: "dgtodo", path: "Sources/dgtodo")
    ]
)
