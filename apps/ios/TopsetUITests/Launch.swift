import XCTest

/// Launches the debug app the way the sweep and the performance tests need
/// it: from an empty phone unless told otherwise, onto one screen, in a
/// pinned appearance and text size.
enum Launch {
    /// The largest accessibility text size iOS offers.
    static let largestText = "UICTContentSizeCategoryAccessibilityXXXL"

    struct Options {
        var screen: String?
        var seeded = true
        /// The DemoSeed lifter a seeded launch loads, such as week3 or year.
        var seed = "week3"
        var fresh = true
        var appearance = "light"
        var textSize: String?
        var perfFile: URL?
        /// Where the app notes what it is busy with (`StackNotes`).
        var stacks: URL?
    }

    /// Starts Topset with `options` and waits until it is in front.
    @MainActor
    static func app(_ options: Options) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-TopsetAppearance", options.appearance]
        if options.fresh { arguments += ["-TopsetFresh", "YES"] }
        if options.seeded { arguments += ["-TopsetSeed", options.seed] }
        if let screen = options.screen { arguments += ["-TopsetScreen", screen] }
        if let size = options.textSize { arguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launchArguments = arguments
        if let file = options.perfFile {
            try? FileManager.default.removeItem(at: file)
            app.launchEnvironment["TOPSET_PERF_FILE"] = file.path
        }
        if let stacks = options.stacks { app.launchEnvironment["TOPSET_STACKS"] = stacks.path }
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 30)
        return app
    }

    /// Waits without polling the app, so a screen can finish opening.
    @MainActor
    static func settle(_ seconds: TimeInterval) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: seconds)
    }
}
