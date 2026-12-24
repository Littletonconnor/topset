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
// Pure targets (Training, Contracts, APIClient) and Store stay nonisolated.
let uiSettings: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

let openAPIRuntime: Target.Dependency = .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime")
let httpTypes: Target.Dependency = .product(name: "HTTPTypes", package: "swift-http-types")

let package = Package(
    name: "TopsetKit",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "AppFeature", targets: ["AppFeature"]),
        // The widget extension's views; it links nothing that opens the database.
        .library(name: "Widgets", targets: ["Widgets"]),
        // The share extension's hand-off to the app through the App Group.
        .library(name: "Activities", targets: ["Activities"]),
    ],
    // The runtime the generated API types and client in Contracts/Generated and
    // APIClient/Generated are written against. Pinned exactly, like every
    // dependency, and kept in step with scripts/openapi's generator.
    dependencies: [
        .package(url: "https://github.com/apple/swift-openapi-runtime", exact: "1.13.4"),
        .package(url: "https://github.com/apple/swift-http-types", exact: "1.8.0"),
    ],
    targets: [
        // Sentry: crash, hang and out-of-memory reports from release builds. AppFeature links it for the app,
        // and Widgets for the widget extension, which is its own process.
        // This is the prebuilt framework that sentry-cocoa's "Sentry" product points at, pinned by version
        // and checksum. Depending on it directly skips cloning sentry-cocoa's repository: about a gigabyte
        // that every CI run either downloaded or restored from cache before compiling anything.
        .binaryTarget(
            name: "Sentry",
            url: "https://github.com/getsentry/sentry-cocoa/releases/download/9.37.0/Sentry.xcframework.zip",
            checksum: "93ce95ade665fa27cc05c9b3e644cc4c9c599b39aaa49dae5b9b79041db30126"
        ),

        // The training math, ported from packages/training. Plain Swift with no
        // Apple-only frameworks, so it builds and tests on Linux too.
        .target(name: "Training"),

        // The wire types shared with the API: ids and session records, encoded
        // exactly as packages/schema describes them, and the types generated
        // from its openapi.json. Plain Swift, like Training.
        .target(name: "Contracts", dependencies: [openAPIRuntime]),

        // HTTP calls to the Topset API, and the client generated from
        // openapi.json. Only Store may import it, so no screen can wait on the
        // network (RFC 0008).
        .target(name: "APIClient", dependencies: ["Contracts", openAPIRuntime, httpTypes]),

        // Tokens, shared components and the exercise drawings.
        .target(
            name: "DesignSystem",
            resources: [
                .process("ExerciseIcons.xcassets"), .process("Barbell.xcassets"), .process("GymGear.xcassets"),
                .process("Land.xcassets"),
                .copy("ExerciseIconMap.json"), .copy("DrawingFeet.json"),
                .copy("Guides/guides.json"),
            ],
            swiftSettings: uiSettings
        ),

        // The on-device database, the bundled catalog and sync. Nonisolated by
        // default so its models can be used by the sync actor; the types that
        // drive screens are marked @MainActor one by one.
        .target(
            name: "Store",
            dependencies: ["Contracts", "Training", "APIClient"],
            resources: [
                .copy("Catalog/exercises.json"), .copy("Catalog/equipment.json"), .copy("Catalog/programs.json"),
            ]
        ),

        // The Live Activity's data and buttons, the widgets' snapshot and the
        // deep links, shared by the app and its widget extension.
        .target(name: "Activities", swiftSettings: uiSettings),

        // Apple Health: the only target that imports HealthKit. Reads recent
        // days into Store and writes finished workouts back.
        .target(name: "Health", dependencies: ["Store", "Training", "Contracts"], swiftSettings: uiSettings),

        // The widgets and the Live Activity's views, for the widget extension.
        .target(
            name: "Widgets", dependencies: ["Activities", "DesignSystem", "Sentry"], swiftSettings: uiSettings,
            linkerSettings: [.linkedLibrary("c++")]),

        // Features: one target each, and they never import each other.
        .target(
            name: "Home", dependencies: ["DesignSystem", "Store", "Training", "Contracts", "Activities"],
            swiftSettings: uiSettings),
        .target(
            name: "Logging", dependencies: ["DesignSystem", "Store", "Training", "Contracts", "Activities"],
            swiftSettings: uiSettings),
        .target(
            name: "Onboarding", dependencies: ["DesignSystem", "Store", "Training", "Contracts"],
            swiftSettings: uiSettings),
        .target(
            name: "Programs", dependencies: ["DesignSystem", "Store", "Contracts", "Training"],
            swiftSettings: uiSettings
        ),
        .target(
            name: "Proposals", dependencies: ["DesignSystem", "Store", "Contracts", "Training"],
            swiftSettings: uiSettings),
        .target(
            name: "History", dependencies: ["DesignSystem", "Store", "Training", "Contracts"], swiftSettings: uiSettings
        ),
        // The Friends tab, a friend's page, adding a friend and what friends see.
        .target(
            name: "Friends", dependencies: ["DesignSystem", "Store", "Training", "Contracts"],
            swiftSettings: uiSettings),
        .target(
            name: "Settings", dependencies: ["DesignSystem", "Store", "Training", "Contracts"],
            swiftSettings: uiSettings),

        // Tabs and navigation. The only target that knows every feature.
        .target(
            name: "AppFeature",
            dependencies: [
                "DesignSystem", "Store", "Training", "Contracts", "Activities", "Health", "Home", "Logging",
                "Onboarding",
                "Programs", "Proposals", "History", "Settings", "Friends", "Sentry",
            ],
            swiftSettings: uiSettings,
            // The framework is static and written partly in C++, so the app links the C++ runtime it needs.
            linkerSettings: [.linkedLibrary("c++")]
        ),

        .testTarget(name: "TrainingTests", dependencies: ["Training"]),
        .testTarget(name: "ContractsTests", dependencies: ["Contracts"]),
        .testTarget(name: "APIClientTests", dependencies: ["APIClient", "Contracts"]),
        // Baselines holds the reviewed component images the gallery test compares with.
        .testTarget(
            name: "DesignSystemTests", dependencies: ["DesignSystem"], exclude: ["Baselines"], swiftSettings: uiSettings
        ),
        .testTarget(name: "StoreTests", dependencies: ["Store", "Contracts", "Training", "APIClient"]),
        .testTarget(name: "ActivitiesTests", dependencies: ["Activities"], swiftSettings: uiSettings),
        .testTarget(name: "HealthTests", dependencies: ["Health", "Store", "Training"], swiftSettings: uiSettings),
        .testTarget(
            name: "WidgetsTests", dependencies: ["Widgets", "Activities", "Sentry"], swiftSettings: uiSettings),
        .testTarget(
            name: "HomeTests", dependencies: ["Home", "Store", "Training", "Activities"], swiftSettings: uiSettings),
        .testTarget(
            name: "LoggingTests",
            dependencies: ["Logging", "Store", "Training", "Activities"],
            swiftSettings: uiSettings
        ),
        .testTarget(
            name: "OnboardingTests", dependencies: ["Onboarding", "Store", "Training", "Contracts"],
            swiftSettings: uiSettings),
        .testTarget(
            name: "HistoryTests", dependencies: ["History", "Store", "Contracts", "Training"], swiftSettings: uiSettings
        ),
        .testTarget(
            name: "ProgramsTests", dependencies: ["Programs", "DesignSystem", "Store", "Contracts", "Training"],
            swiftSettings: uiSettings),
        .testTarget(
            name: "ProposalsTests", dependencies: ["Proposals", "Store", "Contracts"], swiftSettings: uiSettings),
        .testTarget(
            name: "SettingsTests", dependencies: ["Settings", "Store", "Training", "Contracts"],
            swiftSettings: uiSettings),
        .testTarget(
            name: "FriendsTests", dependencies: ["Friends", "DesignSystem", "Store", "Contracts", "Training"],
            swiftSettings: uiSettings),
        .testTarget(
            name: "AppFeatureTests", dependencies: ["AppFeature", "Health", "Store", "Training", "Sentry"],
            swiftSettings: uiSettings),
    ]
)

// The binary target, Sentry, is prebuilt and takes no settings.
for target in package.targets where target.type != .binary {
    target.swiftSettings = (target.swiftSettings ?? []) + strictSettings
}
