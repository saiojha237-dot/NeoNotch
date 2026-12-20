// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "NeoNotch",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "NeoNotch", targets: ["NeoNotch"])
    ],
    targets: [
        .executableTarget(
            name: "NeoNotch",
            path: "Sources/NeoNotch"
        )
    ]
)
