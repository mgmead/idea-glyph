// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "IGClient",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "IGClientApp", targets: ["IGClientApp"]),
        .library(name: "IGCore", targets: ["IGCore"])    
    ],
    dependencies: [
        // No external dependencies for MVP
    ],
    targets: [
        .target(
            name: "IGCore",
            dependencies: [],
            path: "Sources/IGCore"
        ),
        .executableTarget(
            name: "IGClientApp",
            dependencies: ["IGCore"],
            path: "Sources/IGClientApp"
        )
    ]
)

