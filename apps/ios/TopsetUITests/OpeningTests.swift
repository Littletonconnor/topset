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
        /// A menu's button to tap first.
        var menu: String?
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
        time(.init(name: "cardio", screen: "history", seed: "runner", opens: "Cardio"))
    }

    @MainActor func testFriendPages() {
        time(.init(name: "friends", screen: "you", seed: "friends", opens: "Friends"))
        time(.init(name: "friend", screen: "you", seed: "friends", path: ["Friends"], opens: "Riley, Push"))
        time(.init(name: "challenge", screen: "you", seed: "friends", path: ["Friends"], opens: "You’re 2nd of 3"))
        time(
            .init(
                name: "add-friends", screen: "you", seed: "friends", path: ["Friends"], opens: "Add friends",
                closes: "Close", menu: "Add"))
    }

    @MainActor func testSettingsPages() {
        time(.init(name: "gym", screen: "you", opens: "Gym"))
        time(.init(name: "training", screen: "you", opens: "Training"))
    }

    /// The four tabs in turn, on a phone with a year of training.
    @MainActor func testTabs() {
        let app = Launch.app(.init(screen: "home", seed: "year", perfFile: perf))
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
        for name in names { write("tab-\(name) \(turns[name, default: []].joined(separator: " | "))") }
        app.terminate()
    }

    /// Today, History and a friend scrolled fast, down and up.
    @MainActor func testScrolling() {
        for (screen, seed) in [("home", "friends"), ("history", "year"), ("you", "year")] {
            let app = Launch.app(.init(screen: screen, seed: seed, perfFile: perf))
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
            write("scroll-\(screen) \(turns.joined(separator: " | "))")
            app.terminate()
        }
    }

    /// A workout's sets checked off one after another.
    @MainActor func testSets() {
        let app = Launch.app(.init(screen: "workout", perfFile: perf))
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
        write("log-set \(turns.joined(separator: " | "))")
        app.terminate()
    }

}

extension OpeningTests {
    /// Opens and closes one screen, first with everything new to the app and then again and again.
    @MainActor private func time(_ opening: Opening) {
        let app = Launch.app(.init(screen: opening.screen, seed: opening.seed, perfFile: perf))
        defer { app.terminate() }
        Launch.settle(3)
        for step in opening.path {
            guard let point = find(step, in: app) else { return missing(step, opening, app) }
            point.tap()
            Launch.settle(2)
        }
        let menu = opening.menu.flatMap { find($0, in: app) }
        guard opening.menu == nil || menu != nil else { return missing(opening.menu ?? "", opening, app) }
        menu?.tap()
        if menu != nil { Launch.settle(1) }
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
            if let menu {
                menu.tap()
                Launch.settle(1)
            }
            turns.append(window { opens.tap() })
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = opening.name
        add(shot)
        write("\(opening.name) \(turns.joined(separator: " | "))")
    }

    @MainActor private func missing(_ words: String, _ opening: Opening, _ app: XCUIApplication) {
        let labels = app.buttons.allElementsBoundByIndex.prefix(40).map(\.label)
        write("\(opening.name) could not find “\(words)” among \(labels)")
    }

    /// Where the button that starts with `words` is, scrolling down to it.
    @MainActor private func find(_ words: String, in app: XCUIApplication) -> XCUICoordinate? {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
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

    /// Asks the Mac to note what the app does from here, and waits until it has begun.
    @MainActor private func note(_ name: String) {
        guard let folder else { return }
        let file = folder.appending(path: "sampling")
        try? Data(name.utf8).write(to: file)
        for _ in 0..<120 where FileManager.default.fileExists(atPath: file.path) { Launch.settle(0.5) }
        Launch.settle(1)
    }
}
