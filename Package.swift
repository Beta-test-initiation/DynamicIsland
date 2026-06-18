// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Noctuary",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Noctuary",
            path: "Sources/Noctuary"
        )
    ]
)
