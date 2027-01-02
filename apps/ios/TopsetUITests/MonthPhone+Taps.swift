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
                press(uncovered(found))
                return true
            }
            if below, scrolls < 6 {
                scrolls += 1
                app.swipeUp(velocity: .slow)
            }
            Launch.settle(0.4)
        } while Date() < end || (below && scrolls < 6)
        if !optional { problem("nothing on screen says “\(words)”", keeping: "missing-\(TourCamera.slug(words))") }
        return false
    }

    /// Goes to a tab. A page scrolled down shrinks the bar to the tab you are on, and a tap on it brings the rest back.
    @discardableResult
    func goTo(_ tab: String, within seconds: Double = 6, optional: Bool = false) -> Bool {
        let screen = look()
        let onBar = screen.nodes.filter { $0.kind == .button && screen.isTab($0) }
        if onBar.count == 1, let only = onBar.first, only.label != tab {
            press(only)
            Launch.settle(0.8)
        }
        return tap(tab, within: seconds, optional: optional)
    }

    /// Waits for `words` to show; a problem when they never do.
    func waitFor(_ words: String, within seconds: Double = 25, optional: Bool = false) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        repeat {
            if look().says(words) { return true }
            Launch.settle(0.5)
        } while Date() < end
        if !optional { problem("“\(words)” never showed", keeping: "missing-\(TourCamera.slug(words))") }
        return false
    }

    /// Scrolls down the page until a control passes `test`, and clear of the bars; nil when none does.
    /// Opens the rest of a list Today keeps short on the way.
    func find(_ test: (MonthScreen.Node) -> Bool) -> MonthScreen.Node? {
        for _ in 0..<6 {
            if let node = look().nodes.last(where: { $0.kind == .button && $0.isEnabled && test($0) }) {
                return uncovered(node)
            }
            if let more = look().nodes.last(where: { $0.label.wholeMatch(of: /Show \d+ more/) != nil }) {
                press(uncovered(more))
                continue
            }
            scrollDown()
        }
        return nil
    }

    /// Scrolls until the tab bar, Today's pinned Start, the title or the screen's edge no longer covers `node`, as a
    /// thumb would.
    func uncovered(_ node: MonthScreen.Node) -> MonthScreen.Node {
        var node = node
        for _ in 0..<4 {
            let screen = look()
            guard let floor = screen.floor(for: node), !screen.isTab(node), !screen.isInTitleBar(node) else {
                return node
            }
            if node.frame.maxX > app.frame.width, node.frame.width < app.frame.width, node.frame.maxY < floor {
                // A card further along its row.
                swipeShelf(at: node.point.y)
            } else if node.frame.maxY > floor {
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

    /// Brings the next card of a row that scrolls sideways into view.
    func swipeShelf(at height: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: app.frame.width - 60, dy: height))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: -260, dy: 0)))
    }

    func tap(at point: CGPoint) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: point.x, dy: point.y)).tap()
    }

    /// Types once a field is ready for it. A busy Mac can take seconds to put the cursor in one; a person taps it.
    func enter(_ text: String) {
        if !waitForCursor(8) {
            let field = app.textFields.firstMatch
            // A tap on a field that isn't there would end the whole test.
            if field.exists { field.tap() }
            guard waitForCursor(8) else {
                return problem("no field took the cursor to type “\(text)”", keeping: "no-cursor")
            }
        }
        putAwayTypingTip()
        app.typeText(text)
        putAwayTypingTip()
    }

    /// A phone's first keyboard explains sliding from letter to letter, over the keys, until someone taps Continue.
    private func putAwayTypingTip() {
        if look().says("Speed up your typing") { tap("Continue") }
    }

    private func waitForCursor(_ seconds: Double) -> Bool {
        let focused = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true"))
        let end = Date().addingTimeInterval(seconds)
        repeat {
            if focused.firstMatch.exists || app.keyboards.firstMatch.exists { return true }
            Launch.settle(0.4)
        } while Date() < end
        return false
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
