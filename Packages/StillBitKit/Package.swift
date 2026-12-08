// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StillBitKit",
    defaultLocalization: "en",
    // macOS is listed only so `swift test` can run the Foundation-only core on the Mac.
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "StillBitCore", targets: ["StillBitCore"]),
        .library(name: "StillBitScreenTime", targets: ["StillBitScreenTime"]),
        .library(name: "StillBitDesign", targets: ["StillBitDesign"]),
    ],
    targets: [
        // Pure logic: models, rules, BlockingEngine, SharedStore. Foundation only.
        .target(name: "StillBitCore"),
        // Adapters over FamilyControls / ManagedSettings / DeviceActivity (iOS only).
        .target(name: "StillBitScreenTime", dependencies: ["StillBitCore"]),
        // Design tokens and shared SwiftUI components.
        .target(name: "StillBitDesign", dependencies: ["StillBitCore"]),
        .testTarget(name: "StillBitCoreTests", dependencies: ["StillBitCore"]),
    ]
)
