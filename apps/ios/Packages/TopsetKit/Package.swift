// swift-tools-version: 6.2
import PackageDescription

// Every target gets the same compiler settings, applied in one loop at the
// bottom, so a new target cannot miss them (RFC 0002, Tradeoffs).
//
// - Swift 6 language mode is the default for tools version 6.2, which turns on
//   complete data-race checking.
// - Warnings become errors in `pnpm ios:test`, which passes
//   SWIFT_TREAT_WARNINGS_AS_ERRORS. It cannot live here: Xcode builds a
//   package that an app depends on with warnings suppressed, and the two
//   flags conflict.
// - Approachable concurrency: async functions run on their caller's actor
//   (SE-0461) and conformances inherit isolation (SE-0470).
let strictSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

// UI targets default to the main actor (SE-0466): SwiftUI views and their
// state live there anyway, and background work then has to opt out by name.
// Pure targets such as Training and Contracts will stay nonisolated.
let uiSettings: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

let package = Package(
    name: "TopsetKit",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "AppFeature", targets: ["AppFeature"])
    ],
    targets: [
        // Tokens and shared components. Imports nothing else in the package.
        .target(name: "DesignSystem", swiftSettings: uiSettings),

        // The on-device database. Screens read and write here first; sync
        // comes later and will be the only code that reaches the network.
        .target(name: "Store", swiftSettings: uiSettings),

        // Features: one target each, and they never import each other.
        .target(name: "Home", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings),
        .target(name: "Programs", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings),
        .target(name: "History", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings),
        .target(name: "Settings", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings),

        // Tabs and navigation. The only target that knows every feature.
        .target(
            name: "AppFeature",
            dependencies: ["DesignSystem", "Store", "Home", "Programs", "History", "Settings"],
            swiftSettings: uiSettings
        ),

        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"], swiftSettings: uiSettings),
        .testTarget(name: "StoreTests", dependencies: ["Store"], swiftSettings: uiSettings),
        .testTarget(name: "AppFeatureTests", dependencies: ["AppFeature"], swiftSettings: uiSettings),
    ]
)

for target in package.targets {
    target.swiftSettings = (target.swiftSettings ?? []) + strictSettings
}
