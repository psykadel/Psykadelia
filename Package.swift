// swift-tools-version: 5.10
import PackageDescription
import Foundation

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let package = Package(
    name: "Psykadelia", platforms: [.macOS("14.2")],
    targets: [
        .target(name: "Bridge"),
        .executableTarget(name: "Psykadelia", dependencies: ["Bridge"], linkerSettings: [
            .unsafeFlags(["-L", root + "/engine/target/release"]), .linkedLibrary("tide"),
            .linkedFramework("Metal"), .linkedFramework("QuartzCore"), .linkedFramework("CoreAudio"),
            .linkedFramework("AVFoundation"),
            .linkedFramework("CoreGraphics"), .linkedFramework("IOKit"), .linkedFramework("AppKit"),
            .linkedFramework("Security"), .linkedFramework("SystemConfiguration")
        ])
    ]
)
