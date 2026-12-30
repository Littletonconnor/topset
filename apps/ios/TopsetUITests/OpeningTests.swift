import XCTest

/// Opens the screens a lifter opens most, again and again, while the Mac notes what the app is busy with
/// (`scripts/xcode.sh openings`). It passes no verdict: it writes down how long the main thread worked each time a screen
/// opened, and leaves the notes that say on what, to compare two builds on the same Mac.
final class OpeningTests: XCTestCase {
    /// One screen: what to tap to reach the page before it, what opens it, and what goes back.
    fileprivate struct Opening {
        let name: String
        let screen: String
        var seed = "year"
        var path: [String] = []
        let opens: String
        /// The start of the button that closes it; nil is the bar's back button.
        var closes: String?
    }

    private let perf = FileManager.default.temporaryDirectory.appending(path: "topset-openings.json")
    private let folder = ProcessInfo.processInfo.environment["OPENINGS_FOLDER"].map { URL(filePath: $0) }
    private let times = 6

    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testHistoryPages() {
        time(.init(name: "calendar", screen: "history", opens: "Calendar"))
        time(.init(name: "lift", screen: "history", opens: "Barbell Bench Press"))
        time(.init(name: "cardio", screen: "history", seed: "runner", opens: "Outdoor run"))
    }

    @MainActor func testFriendPages() {
        let page = "Friends, See all"
        time(.init(name: "friends", screen: "home", seed: "friends", opens: page))
        time(.init(name: "friend", screen: "home", seed: "friends", path: [page], opens: "Riley"))
        time(.init(name: "challenge", screen: "home", seed: "friends", path: [page], opens: "new bests behind"))
        time(.init(name: "add-friends", screen: "you", seed: "friends", opens: "Friends", closes: "Close"))
    }

    @MainActor func testSettingsPages() {
        time(.init(name: "gym", screen: "you", opens: "My gym"))
        time(.init(name: "training", screen: "you", opens: "Weights, rest"))
    }

    /// Topset opened again and again on a phone with a year of training: milliseconds from the start of its process to its
    /// first frame, its tabs and Today's workout.
    @MainActor func testLaunches() {
        Launch.app(.init(seed: "year", perfFile: perf)).terminate()
        let moments = ["first_frame", "home_ready", "today_shown"]
        let launches = (0..<times).map { _ in
            let app = Launch.app(.init(seeded: false, fresh: false, perfFile: perf))
            Launch.settle(3)
            let marks = PerfReport(file: perf)?.marks ?? [:]
            app.terminate()
            return moments.map { marks[$0].map { "\(Int($0.rounded()))" } ?? "-" }.joined(separator: " ")
        }
        write("launch \(launches.joined(separator: " | "))")
    }

    /// The four tabs in turn, on a phone with a year of training.
    @MainActor func testTabs() {
        let app = Launch.app(.init(screen: "home", seed: "year", perfFile: perf, stacks: folder))
        Launch.settle(3)
        let bar = app.tabBars.buttons
        let names = ["Train", "History", "You", "Today"]
        let points = names.map { place(of: bar[$0].firstMatch, in: app) }
        note("tabs")
        var turns: [String: [String]] = [:]
        for _ in 0..<times {
            for (name, point) in zip(names, points) {
                turns[name, default: []].append(window { point.tap() })
            }
        }
        noted()
        for name in names { write("tab-\(name) \(turns[name, default: []].joined(separator: " | "))") }
        app.terminate()
    }

    /// Today, History and a friend scrolled fast, down and up.
    @MainActor func testScrolling() {
        for (screen, seed) in [("home", "friends"), ("history", "year"), ("you", "year")] {
            let app = Launch.app(.init(screen: screen, seed: seed, perfFile: perf, stacks: folder))
            Launch.settle(3)
            let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
            note("scroll-\(screen)")
            let turns = (0..<4).map { _ in
                window {
                    low.press(forDuration: 0.01, thenDragTo: high, withVelocity: .fast, thenHoldForDuration: 0)
                    low.press(forDuration: 0.01, thenDragTo: high, withVelocity: .fast, thenHoldForDuration: 0)
                    high.press(forDuration: 0.01, thenDragTo: low, withVelocity: .fast, thenHoldForDuration: 0)
                    high.press(forDuration: 0.01, thenDragTo: low, withVelocity: .fast, thenHoldForDuration: 0)
                }
            }
            noted()
            write("scroll-\(screen) \(turns.joined(separator: " | "))")
            app.terminate()
        }
    }

    /// A workout's sets checked off one after another.
    @MainActor func testSets() {
        let app = Launch.app(.init(screen: "workout", perfFile: perf, stacks: folder))
        Launch.settle(3)
        note("sets")
        var turns: [String] = []
        for _ in 0..<times {
            let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'"))
            guard let check = checks.allElementsBoundByIndex.first(where: \.isHittable) else { break }
            let point = place(of: check, in: app)
            turns.append(window { point.tap() })
            if app.buttons["Delete"].exists {
                for digit in ["9", "5"] { app.buttons[digit].firstMatch.tap() }
            }
        }
        noted()
        write("log-set \(turns.joined(separator: " | "))")
        app.terminate()
    }

}

extension OpeningTests {
    /// Opens and closes one screen, first with everything new to the app and then again and again.
    @MainActor private func time(_ opening: Opening) {
        let app = Launch.app(.init(screen: opening.screen, seed: opening.seed, perfFile: perf, stacks: folder))
        defer { app.terminate() }
        Launch.settle(3)
        for step in opening.path {
            guard let point = find(step, in: app) else { return missing(step, opening, app) }
            point.tap()
            Launch.settle(2)
        }
        guard let opens = find(opening.opens, in: app) else { return missing(opening.opens, opening, app) }
        note(opening.name)
        var turns = [window { opens.tap() }]
        let back: XCUIElement
        if let closes = opening.closes {
            back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", closes)).firstMatch
        } else {
            back = app.navigationBars.buttons.firstMatch
        }
        guard back.waitForExistence(timeout: 5) else { return missing("back", opening, app) }
        let closes = place(of: back, in: app)
        for _ in 1..<times {
            closes.tap()
            Launch.settle(1.2)
            turns.append(window { opens.tap() })
        }
        noted()
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = opening.name
        add(shot)
        write("\(opening.name) \(turns.joined(separator: " | "))")
    }

    @MainActor private func missing(_ words: String, _ opening: Opening, _ app: XCUIApplication) {
        let labels = app.buttons.allElementsBoundByIndex.prefix(40).map(\.label)
        write("\(opening.name) could not find “\(words)” among \(labels)")
    }

    /// Where the button that says `words` is, scrolling down to it.
    @MainActor private func find(_ words: String, in app: XCUIApplication) -> XCUICoordinate? {
        let button = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        _ = button.waitForExistence(timeout: 6)
        for _ in 0..<5 where !(button.exists && button.isHittable) { app.swipeUp(velocity: .slow) }
        guard button.exists, button.isHittable else { return nil }
        Launch.settle(1)
        return place(of: button, in: app)
    }

    /// Where it is now, to tap without XCTest looking for it again on the app's main thread.
    @MainActor private func place(of element: XCUIElement, in app: XCUIApplication) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: element.frame.midX, dy: element.frame.midY))
    }

    /// Every turn of the main thread longer than a frame while `body` ran and 1.2 seconds after, in milliseconds.
    @MainActor private func window(_ body: () -> Void) -> String {
        let start = Date()
        body()
        Launch.settle(1.2)
        let end = Date()
        Launch.settle(0.6)
        guard let report = PerfReport(file: perf) else { return "unread" }
        let turns = report.busyTurns.filter {
            $0.at >= start.timeIntervalSince1970 && $0.at <= end.timeIntervalSince1970 && $0.milliseconds > 16
        }
        return turns.map { "\(Int($0.milliseconds.rounded()))" }.joined(separator: " ")
    }

    /// A line for the run's log.
    private func write(_ line: String) {
        guard let folder else { return }
        let file = folder.appending(path: "turns.log")
        let before = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        try? Data((before + line + "\n").utf8).write(to: file)
    }

    /// Has the app note what it does from here, under this name.
    @MainActor private func note(_ name: String) {
        guard let folder else { return }
        try? Data(name.utf8).write(to: folder.appending(path: "begin"))
        Launch.settle(1)
    }

    /// Has it write the notes, and waits until it has.
    @MainActor private func noted() {
        guard let folder else { return }
        let end = folder.appending(path: "end")
        try? Data().write(to: end)
        for _ in 0..<60 where FileManager.default.fileExists(atPath: end.path) { Launch.settle(0.5) }
        for name in ["begin", "end"] { try? FileManager.default.removeItem(at: folder.appending(path: name)) }
    }
}
