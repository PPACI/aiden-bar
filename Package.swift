// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AidenBar",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(name: "AidenCore", targets: ["AidenCore"]),
        .executable(name: "AidenBar", targets: ["AidenBar"]),
    ],
    targets: [
        .target(
            name: "AidenCore",
            path: "Sources/AidenCore"
        ),
        .executableTarget(
            name: "AidenBar",
            dependencies: ["AidenCore"],
            path: "Sources/AidenBar"
        ),
        .executableTarget(
            name: "AidenCoreSelfTest",
            dependencies: ["AidenCore"],
            path: "Tests/AidenCoreSelfTest"
        ),
    ]
)
