import XCTest

/// Lifters at the edges of Topset, each lived for a few days in the real app
/// every night: one who has never lifted, one testing their maxes in kilograms,
/// one who builds their own program and one with six years of training and
/// fifty friends. Every screen they meet is kept as a picture with its words, for Claude to read as that lifter would. A step that
/// isn't there or a tap that does nothing fails the night at its end, so one
/// play names everything wrong, and a lifter who gets stuck never stops the next.
/// `scripts/xcode.sh night` runs it on the month's phone, server and clock.
///
/// A new lifter is a file of its own, played from `testTheNight` on days after
/// the last one's: the clock only goes forward.
final class NightLiftersTests: XCTestCase {
    /// The newest long turn of the main thread already logged, on the app's own clock.
    private var seen: TimeInterval = 0
    private let speed = FileManager.default.temporaryDirectory.appending(path: "topset-night-speed.json")

    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testTheNight() throws {
        let phone = try XCTUnwrap(MonthPhone(), "Run it with scripts/xcode.sh night")
        phone.signal = .good
        play(.init(name: "First-timer", day: 1), on: phone, firstTimer)
        play(.init(name: "Powerlifter", day: 8, seed: "max-day"), on: phone, powerlifter)
        play(.init(name: "Builder", day: 15), on: phone, builder)
        play(.init(name: "At the limits", day: 22, seed: "limits"), on: phone, limits)
        if !phone.problems.isEmpty { XCTFail(phone.problems.joined(separator: "\n")) }
    }

    private struct Lifter {
        let name: String
        /// The day of the month their first one falls on.
        let day: Int
        /// The demo lifter whose training is already on the phone; nil for an empty one.
        var seed: String?
    }

    /// Opens Topset on an emptied phone, signed out, or with a demo lifter on it, and lives one lifter's days.
    @MainActor private func play(_ lifter: Lifter, on phone: MonthPhone, _ days: (MonthPhone) -> Void) {
        let before = phone.problems.count
        phone.log("LIFTER \(lifter.name)")
        phone.go(to: lifter.day, at: 9)
        phone.saved = 0
        phone.launch(fresh: true)
        // Again, with what `launch` can't ask for: the demo lifter, and a file for how long the screen was held up.
        phone.app.terminate()
        if let seed = lifter.seed { phone.app.launchArguments += ["-TopsetSeed", seed] }
        phone.app.launchEnvironment["TOPSET_PERF_FILE"] = speed.path
        phone.app.launch()
        Launch.settle(4)
        days(phone)
        logSpeed(phone, "the rest")
        phone.log("CHECK \(phone.problems.count == before ? "passed" : "FAILED"): \(lifter.name)")
    }

    // MARK: What every lifter does

    /// Does one thing and logs the longest it held the screen up. The Mac is slower than an iPhone and
    /// shared, so this is to compare with other nights, never a problem of its own.
    @MainActor func timed(_ what: String, _ phone: MonthPhone, _ doing: () -> Void) {
        logSpeed(phone, "before \(what)")
        doing()
        logSpeed(phone, what)
    }

    @MainActor private func logSpeed(_ phone: MonthPhone, _ what: String) {
        let turns = PerfReport(file: speed)?.busyTurns.filter { $0.at > seen } ?? []
        guard let longest = turns.map(\.milliseconds).max() else { return }
        seen = turns.map(\.at).max() ?? seen
        let freezes = turns.count { $0.milliseconds >= 250 }
        phone.log("SPEED \(what): held up \(Int(longest)) ms at most, \(freezes) freezes")
    }

    /// Starts what Today offers. False, and a problem, when it offers nothing.
    @MainActor func startToday(_ phone: MonthPhone) -> Bool {
        phone.goTo("Today")
        guard let start = phone.find({ $0.label.hasPrefix("Start ") }) else {
            phone.problem("Today has no workout to start", keeping: "no-start")
            return false
        }
        phone.log("starts \(start.label)")
        // The first workout on a Mac just started once took minutes to open. The Mac notes what the app does (`note_work`
        // in scripts/xcode.sh), which says why.
        if phone.day == 1 {
            try? Data("first-start".utf8).write(to: phone.folder.appending(path: "sampling"))
            Launch.settle(1.5)
        }
        phone.press(start)
        phone.waitForWorkout()
        phone.keep("workout")
        return true
    }

    /// Taps the button at one end of the title bar, for the ones iOS names: back, and the check that says done.
    @MainActor func tapBar(_ end: HorizontalEdge, _ phone: MonthPhone) {
        let screen = phone.look()
        let buttons = screen.nodes.filter { $0.kind == .button && $0.isEnabled && screen.isInTitleBar($0) }
            .sorted { $0.point.x < $1.point.x }
        guard let button = end == .leading ? buttons.first : buttons.last else {
            return phone.problem("the title bar has no button to tap", keeping: "no-bar-button")
        }
        phone.press(button)
    }

    enum HorizontalEdge { case leading, trailing }
}
