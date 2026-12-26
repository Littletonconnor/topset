import XCTest

/// Seeing and tapping: by what is on screen, waiting for it a while.
extension MonthPhone {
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

    /// Scrolls down the page until a control passes `test`, and clear of the bars; nil when none does.
    func find(_ test: (MonthScreen.Node) -> Bool) -> MonthScreen.Node? {
        for _ in 0..<4 {
            if let node = look().nodes.last(where: { $0.kind == .button && $0.isEnabled && test($0) }) {
                return uncovered(node)
            }
            scrollDown()
        }
        return nil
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
