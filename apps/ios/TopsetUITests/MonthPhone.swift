import XCTest

/// The phone LiveMonthTests lives with: Topset on a clock the test sets and a
/// signal it turns down, a camera, and taps that go by what is on screen. The
/// clock and the signal are files in `folder` that the app's clock library and
/// apps/api/test/liveMonthServer.ts read. A tap that finds nothing keeps a
/// "missing" picture and the month goes on, so one run shows everything wrong.
@MainActor
final class MonthPhone {
    enum Signal: String { case good, bad, none }

    let app = XCUIApplication()
    let folder: URL
    private let library: String
    private(set) var day = 1
    /// Pictures kept so far, which numbers them.
    var shots = 0
    private var ahead: TimeInterval = 0

    init?(environment: [String: String] = ProcessInfo.processInfo.environment) {
        guard let folder = environment["MONTH_FOLDER"], let library = environment["MONTH_CLOCK_LIBRARY"] else {
            return nil
        }
        self.folder = URL(filePath: folder)
        self.library = library
    }

    // MARK: Clock and signal

    /// The month's first day, a Monday.
    private static let start = DateComponents(year: 2027, month: 1, day: 11)

    /// Turns the clock to a time on a day of the month; day 1 is the first.
    func go(to day: Int, at hour: Int, _ minute: Int = 0) {
        var date = Self.start
        date.day = (date.day ?? 1) + day - 1
        date.hour = hour
        date.minute = minute
        guard let then = Calendar.current.date(from: date) else { return }
        self.day = day
        set(ahead: then.timeIntervalSinceNow)
        log("— day \(day), \(hour):\(String(format: "%02d", minute))")
    }

    /// Lets time pass.
    func wait(minutes: Double) { set(ahead: ahead + minutes * 60) }

    private func set(ahead seconds: TimeInterval) {
        ahead = seconds
        // Written in place: the app and the server hold this file open.
        let file = folder.appending(path: "clock")
        guard let handle = try? FileHandle(forWritingTo: file) else { return log("no clock file") }
        try? handle.write(contentsOf: withUnsafeBytes(of: seconds) { Data($0) })
        try? handle.close()
    }

    var signal: Signal = .good {
        didSet {
            try? Data(signal.rawValue.utf8).write(to: folder.appending(path: "signal"))
            log("signal \(signal.rawValue)")
        }
    }

    /// Asks the month's server for something of its own, such as every workout
    /// it holds, through files they both read.
    func server(_ question: String) -> String {
        let answer = folder.appending(path: "answer")
        try? FileManager.default.removeItem(at: answer)
        try? Data(question.utf8).write(to: folder.appending(path: "question"), options: .atomic)
        for _ in 0..<40 {
            Launch.settle(0.5)
            if let data = try? Data(contentsOf: answer) { return String(decoding: data, as: UTF8.self) }
        }
        return "no answer"
    }

    // MARK: Opening and closing

    /// Launches Topset, as after iOS has ended it.
    func launch(fresh: Bool = false) {
        app.launchArguments = ["-TopsetServer", "http://127.0.0.1:8790"] + (fresh ? ["-TopsetFresh", "YES"] : [])
        app.launchEnvironment = [
            "DYLD_INSERT_LIBRARIES": library, "MONTH_CLOCK": folder.appending(path: "clock").path,
        ]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 30)
        Launch.settle(2.5)
    }

    /// Comes back to Topset as it was left, perhaps days later.
    func reopen() {
        app.activate()
        _ = app.wait(for: .runningForeground, timeout: 30)
        Launch.settle(2.5)
    }

    /// Leaves Topset for the Home Screen.
    func leave() {
        XCUIDevice.shared.press(.home)
        Launch.settle(1.5)
    }

    /// One day: open the app, see Today, do something, see Today again.
    /// Without `launching`, the app is still open from the last time.
    func day(_ number: Int, at hour: Int, launching: Bool = true, _ doing: () -> Void) {
        leave()
        go(to: number, at: hour)
        if launching {
            app.terminate()
            launch()
        } else {
            reopen()
        }
        if look().button("Minimize") != nil {
            keep("workout-still-open")
            tap("Minimize")
        }
        tap("Today", within: 4)
        keepPage("today")
        doing()
        tap("Today", within: 3, optional: true)
        keep("today-end")
    }

    // MARK: Seeing and tapping

    /// One look at the screen.
    func look() -> MonthScreen { MonthScreen(app) }

    /// Taps the first control on screen whose words start with `words`, waiting for it a while.
    @discardableResult
    func tap(_ words: String, within seconds: Double = 6, optional: Bool = false, below: Bool = false) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        var scrolls = 0
        repeat {
            let screen = look()
            if let found = screen.control(words) {
                tap(at: uncovered(found).point)
                Launch.settle(0.9)
                return true
            }
            if below, scrolls < 6 {
                scrolls += 1
                app.swipeUp(velocity: .slow)
            }
            Launch.settle(0.4)
        } while Date() < end || (below && scrolls < 6)
        if !optional {
            log("MISSING \(words)")
            keep("missing-\(TourCamera.slug(words))")
        }
        return false
    }

    /// Waits for `words` to show; keeps a "missing" picture when they never do.
    func waitFor(_ words: String, within seconds: Double = 25) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        repeat {
            if look().says(words) { return true }
            Launch.settle(0.5)
        } while Date() < end
        log("NEVER SHOWED \(words)")
        keep("missing-\(TourCamera.slug(words))")
        return false
    }

    /// Scrolls until the tab bar or the title no longer covers `node`, as a thumb would.
    func uncovered(_ node: MonthScreen.Node) -> MonthScreen.Node {
        var node = node
        for _ in 0..<4 {
            let screen = look()
            guard let bar = screen.tabBar, !screen.isTab(node), !screen.isInTitleBar(node) else { return node }
            if node.frame.maxY > bar.minY {
                app.swipeUp(velocity: .slow)
            } else if node.point.y < 118 {
                app.swipeDown(velocity: .slow)
            } else {
                return node
            }
            Launch.settle(0.8)
            guard let moved = look().nodes.last(where: { $0.kind == node.kind && $0.label == node.label }) else {
                return node
            }
            node = moved
        }
        return node
    }

    func tap(at point: CGPoint) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: point.x, dy: point.y)).tap()
    }

    func scrollDown() {
        app.swipeUp(velocity: .slow)
        Launch.settle(0.8)
    }

    func scrollUp(_ times: Int = 3) { for _ in 0..<times { app.swipeDown(velocity: .fast) } }

    /// Answers iOS's own questions, which sit over the app.
    func answerSystem(_ answers: [String] = ["Allow", "Allow While Using App", "Don’t Allow", "OK"]) {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.waitForExistence(timeout: 1.5) else { return }
        keep("ios-asks")
        for name in answers where alert.buttons[name].exists { return alert.buttons[name].tap() }
    }
}
