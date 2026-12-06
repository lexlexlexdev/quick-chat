// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuickChat",
    platforms: [.macOS(.v14)],
    dependencies: [.package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1")],
    targets: [
        .executableTarget(
            name: "QuickChat",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            resources: [.copy("TranscriptAssets")],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "QuickChatTests", dependencies: ["QuickChat"])
    ],
    swiftLanguageModes: [.v5]
)
