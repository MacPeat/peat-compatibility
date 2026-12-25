// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "PeatCompatibility",
    platforms: [.macOS(.v27)],
    products: [.library(name: "PeatCompatibility", targets: ["PeatCompatibility"])],
    targets: [
        .target(
            name: "PeatCompatibility",
            path: ".",
            exclude: ["Scripts", "Tests", "README.md", "LICENSE", "db/reports", "db/derived", "db/steam-art.json", "db/anticheat.json", "db/anticheat.LICENSE", "db/LICENSE"],
            sources: ["Sources"],
            resources: [.copy("recipes"), .copy("db/games")]
        ),
        .testTarget(name: "PeatCompatibilityTests", dependencies: ["PeatCompatibility"])
    ],
    swiftLanguageModes: [.v6]
)
