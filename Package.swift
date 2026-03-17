// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ClawkinsVoice",
    platforms: [
        .macOS(.v14),
    ],
    targets: [
        .executableTarget(
            name: "ClawkinsVoice",
            path: "Sources/ClawkinsVoice",
            resources: [
                .copy("App/icon.png"),
            ]
        ),
        .testTarget(
            name: "ClawkinsVoiceTests",
            dependencies: ["ClawkinsVoice"],
            path: "Tests/ClawkinsVoiceTests"
        ),
    ]
)
