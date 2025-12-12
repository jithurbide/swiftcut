// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Swiftcut",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(
            name: "SwiftcutDaemon",
            targets: ["SwiftcutDaemon"]
        ),
        .executable(
            name: "SwiftcutGUI",
            targets: ["SwiftcutGUI"]
        )
    ],
    targets: [
        // Shared code
        .target(
            name: "Shared",
            dependencies: [],
            path: "Sources/Shared"
        ),
        
        // Daemon executable
        .executableTarget(
            name: "SwiftcutDaemon",
            dependencies: ["Shared"],
            path: "Sources/Daemon"
        ),
        
        // GUI executable
        .executableTarget(
            name: "SwiftcutGUI",
            dependencies: ["Shared"],
            path: "Sources/GUI"
        )
    ]
)

