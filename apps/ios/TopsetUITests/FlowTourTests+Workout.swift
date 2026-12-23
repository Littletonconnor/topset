import XCTest

/// Flows tapped through step by step, for what one tap from a start can't
/// reach: a workout from Today's card to its summary.
extension FlowTourTests {
    @MainActor func testWorkoutFlow() { workoutFlow("flow-workout", appearance: "light") }
    @MainActor func testWorkoutFlowDark() { workoutFlow("flow-workout-dark", appearance: "dark") }
    /// With friends: their cheer before the first set, and the lifter's plate going on the bar at the end.
    @MainActor func testFriendsWorkoutFlow() {
        workoutFlow("flow-friends-workout", appearance: "light", seed: "friends")
    }

    @MainActor private func workoutFlow(_ name: String, appearance: String, seed: String = "week3") {
        let camera = TourCamera(test: self)
        let app = Launch.app(Launch.Options(screen: "home", seed: seed, appearance: appearance))
        var step = 0
        func keep(_ what: String) {
            step += 1
            camera.keep(app, "\(name)__\(String(format: "%02d", step))-\(what)")
        }
        keep("today")
        guard tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start '")).firstMatch) else {
            return keep("missing-start")
        }
        keep("open")
        // The lift strip's first drawing opens the first lift.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 42, dy: 151)).tap()
        keep("first-lift")
        let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'"))
        // Past the warm-ups and into working sets, since a workout of
        // warm-ups alone has no summary to show.
        for set in 1...8 {
            let check = onScreen(checks, in: app)
            guard tap(check) else { return keep("missing-check") }
            if app.buttons["Delete"].waitForExistence(timeout: 2) {
                keep("keypad")
                for digit in ["9", "5"] where app.buttons[digit].exists { app.buttons[digit].firstMatch.tap() }
                _ = tap(check)
            }
            keep("set-\(set)-logged")
        }
        app.swipeLeft()
        keep("next-lift")
        if tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'More for'")).firstMatch) {
            keep("lift-menu")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        }
        guard tap(app.navigationBars.buttons["Finish"]) else { return keep("missing-finish") }
        keep("finish-asks")
        _ = tap(app.buttons["Finish and save"])
        for page in 0..<4 {
            keep("summary-\(page)")
            app.swipeUp()
        }
        guard tap(app.buttons["Done"]) else { return keep("missing-done") }
        keep("today-after")
    }

    /// The first match inside the screen: the pager keeps its neighbours' pages, and their buttons, just off it.
    @MainActor private func onScreen(_ query: XCUIElementQuery, in app: XCUIApplication) -> XCUIElement {
        _ = query.firstMatch.waitForExistence(timeout: 6)
        let screen = app.windows.firstMatch.frame
        let shown = query.allElementsBoundByIndex.first { screen.contains($0.frame) }
        return shown ?? query.firstMatch
    }

    /// Waits for `element` and taps it; false when it never showed or can't be
    /// tapped (off the screen or covered), so the flow keeps a "missing" shot
    /// instead of failing the test.
    @MainActor private func tap(_ element: XCUIElement) -> Bool {
        guard element.waitForExistence(timeout: 6), element.isHittable else { return false }
        element.tap()
        return true
    }
}
