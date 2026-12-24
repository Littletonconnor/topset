import XCTest

/// The iPhone rows of `perf-budgets.json`, measured on the simulator with
/// the debug app's probe. Each path runs five times and its median must stay
/// within the budget the file names. Simulator numbers are a regression
/// alarm, not the truth: a phone is faster, a debug build slower.
final class PerfTests: XCTestCase {
    private let file = FileManager.default.temporaryDirectory.appending(path: "topset-perf.json")
    private let runs = 5

    override func setUp() {
        continueAfterFailure = true
    }

    /// "cold_launch" and "home_ready": process start to first frame, and to
    /// the tabs with Home in front, on a phone that already has the lifter.
    @MainActor func testLaunch() {
        Launch.app(.init(perfFile: file)).terminate()
        var firstFrame: [Double] = []
        var home: [Double] = []
        for _ in 0..<runs {
            let app = Launch.app(.init(fresh: false, perfFile: file))
            let marks = waitForMarks(["first_frame", "home_ready"])
            firstFrame += marks["first_frame"].map { [$0] } ?? []
            home += marks["home_ready"].map { [$0] } ?? []
            app.terminate()
        }
        expect(firstFrame, within: "cold_launch")
        expect(home, within: "home_ready")
    }

    /// "resume_workout": a workout left running opens again on launch;
    /// measured from Home's first frame to the workout's.
    @MainActor func testResumeWorkout() {
        let start = Launch.app(.init(screen: "workout", perfFile: file))
        Launch.settle(2)
        start.terminate()
        var resume: [Double] = []
        for _ in 0..<runs {
            let app = Launch.app(.init(fresh: false, perfFile: file))
            let marks = waitForMarks(["home_ready", "resume_workout"])
            if let home = marks["home_ready"], let workout = marks["resume_workout"] { resume.append(workout - home) }
            app.terminate()
        }
        expect(resume, within: "resume_workout")
    }

    /// "tap_handler" and "open_screen": switching tabs, no turn of the main
    /// thread (the tap, the view updates and the render commit it causes)
    /// takes longer than the tap budget, and no screen drops more frames than
    /// its budget while it opens.
    @MainActor func testTabSwitches() {
        let app = Launch.app(.init(perfFile: file))
        Launch.settle(2)
        // Found before the window opens: XCTest reads the screen on the app's main thread.
        // An open iPhone Duo stands the tabs in a bar at the side, which is no tab bar to XCTest.
        let bar = app.tabBars.firstMatch.exists ? app.tabBars.buttons : app.buttons
        let tabs = ["Programs", "History", "You", "Today"].map { bar[$0].firstMatch.place(in: app) }
        var worstTurn: [Double] = []
        var worstDropped: [Double] = []
        for _ in 0..<runs {
            let seen = window {
                for tab in tabs {
                    tab.tap()
                    Launch.settle(0.5)
                }
            }
            let frameTime = report()?.frameMilliseconds ?? 1000 / 60
            worstTurn.append(seen.longestTurn)
            worstDropped.append(seen.frames.map { ($0.hitchMilliseconds / frameTime).rounded(.up) }.max() ?? 0)
        }
        app.terminate()
        expect(worstTurn, within: "tap_handler")
        expect(worstDropped, within: "open_screen")
    }

    /// "scroll_hitches": milliseconds of hitching per second of scrolling
    /// Today, History's lifts list, its calendar and an exercise's page.
    @MainActor func testScrolling() {
        var ratios: [Double] = []
        for screen in ["home", "history", "history-calendar", "exercise"] {
            let app = Launch.app(.init(screen: screen, perfFile: file))
            Launch.settle(2)
            for _ in 0..<runs {
                // The swipes and the half second the list keeps gliding after
                // them, as Apple's scroll metric counts scrolling and deceleration.
                let started = Date()
                let seen = window {
                    app.swipeUp(velocity: .fast)
                    app.swipeDown(velocity: .fast)
                    Launch.settle(0.5)
                }
                let seconds = Date().timeIntervalSince(started)
                Launch.settle(1)
                ratios.append(seen.frames.map(\.hitchMilliseconds).reduce(0, +) / seconds)
            }
            app.terminate()
        }
        expect(ratios, within: "scroll_hitches")
    }

    /// "log_set_tap": a set's check tapped, with the picture above the sets on
    /// screen. The longest turn of the main thread until half a second later
    /// covers the save, the rest bar and the plates that slide on for the next set.
    @MainActor func testLogSet() {
        let app = Launch.app(.init(screen: "workout", perfFile: file))
        Launch.settle(3)
        var turns: [Double] = []
        for _ in 0..<runs {
            let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'"))
            guard let check = checks.allElementsBoundByIndex.first(where: \.isHittable) else { break }
            // Found before the window opens: XCTest reads the screen on the app's main thread.
            let point = check.place(in: app)
            let seen = window {
                point.tap()
                Launch.settle(0.5)
            }
            // A set with no weight yet opens the keypad, which logs nothing.
            if app.buttons["Delete"].exists {
                for digit in ["9", "5"] { app.buttons[digit].firstMatch.tap() }
                continue
            }
            turns.append(seen.longestTurn)
        }
        app.terminate()
        expect(turns, within: "log_set_tap")
    }

    /// "hangs": no turn of the main thread in the logging flow takes the
    /// budget or longer.
    /// MetricKit and Sentry watch the same in the field.
    @MainActor func testNoHangsInWorkout() {
        var longest: [Double] = []
        for _ in 0..<runs {
            var app = XCUIApplication()
            let seen = window {
                app = Launch.app(.init(screen: "workout", perfFile: file))
                Launch.settle(2)
                app.swipeUp()
                Launch.settle(1)
            }
            longest.append(seen.longestTurn)
            app.terminate()
        }
        // "None at or over": one hang in any run fails, not just a typical run.
        expect(longest, within: "hangs", inclusive: false, worstRun: true)
    }

    // MARK: - Reading the probe

    @MainActor private func report() -> PerfReport? {
        PerfReport(file: file)
    }

    /// Waits up to ten seconds for the app to write each mark.
    @MainActor private func waitForMarks(_ names: [String]) -> [String: Double] {
        for _ in 0..<20 {
            if let marks = report()?.marks, names.allSatisfy({ marks[$0] != nil }) { return marks }
            Launch.settle(0.5)
        }
        XCTFail("The app never wrote \(names.joined(separator: ", ")). Is it a debug build?")
        return report()?.marks ?? [:]
    }

    /// Runs `body` and returns the late frames and the longest main-thread
    /// turn seen while it ran, once the probe has written them.
    @MainActor private func window(_ body: () -> Void) -> (frames: [PerfReport.LateFrame], longestTurn: Double) {
        let start = Date()
        body()
        let end = Date()
        Launch.settle(0.7)
        guard let report = report() else { return ([], 0) }
        return (report.frames(from: start, to: end), report.longestTurn(from: start, to: end))
    }

    /// Fails when the median of `values` (or with `worstRun`, the largest)
    /// passes the budget named `id`.
    @MainActor private func expect(
        _ values: [Double], within id: String, inclusive: Bool = true, worstRun: Bool = false
    ) {
        guard let limit = Budgets.limit(id) else {
            XCTFail("\(id): no limit. Run through `scripts/xcode.sh perf`, which passes perf-budgets.json.")
            return
        }
        guard let median = worstRun ? values.max() : values.median else {
            XCTFail("\(id): nothing was measured.")
            return
        }
        let shown = (median * 10).rounded() / 10
        let label = worstRun ? "worst" : "median"
        let attachment = XCTAttachment(string: "\(id): \(label) \(shown) of \(values.map { ($0 * 10).rounded() / 10 })")
        attachment.name = id
        attachment.lifetime = .keepAlways
        add(attachment)
        let within = inclusive ? median <= limit : median < limit
        XCTAssertTrue(within, "\(id): \(label) \(shown) is over the budget of \(limit).")
    }
}

extension XCUIElement {
    /// Where it is now, to tap without XCTest looking for it again.
    @MainActor fileprivate func place(in app: XCUIApplication) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
    }
}
