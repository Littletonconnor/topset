import XCTest

/// A new lifter's first day with no AI connected, tapped through the way a
/// person would: the two required questions, every setup step, Build it for
/// me, the first workout with one set logged, and History showing it. It
/// starts on About you, as sign-in needs a real account. `pnpm ios:journey`
/// runs it; a screenshot is kept at each stop.
final class FirstWeekJourneyTests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testFirstDayWithoutAI() {
        app = Launch.app(Launch.Options(screen: "signin-about", seeded: false))

        // About you: a goal and how long they have lifted; the name stays empty.
        tap(app.staticTexts["Muscle"].firstMatch, "the muscle goal")
        tap(app.buttons["Under a year"], "the Under a year segment")
        keep("about-you")
        tap(app.buttons["Continue"], "Continue on About you")

        // Your week, your gym and how weights go up keep what they show.
        for step in ["your-week", "your-gym", "progression"] {
            keep(step)
            tap(app.buttons["Continue"], "Continue on \(step)")
        }
        // The Health and notification primers wait: a person often says Not now.
        for step in ["health", "notifications", "import"] {
            keep(step)
            tap(app.buttons["Not now"], "Not now on \(step)")
        }
        keep("connect-ai")
        tap(app.navigationBars.buttons["Skip"], "Skip on Connect your AI")

        // The first program, built by Topset's own rules.
        keep("first-program")
        tap(app.staticTexts["Build it for me"].firstMatch, "Build it for me")
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save and start'")).firstMatch
        keep("built-for-you")
        tap(save, "Save and start")

        // Home's Today card starts the first day, today or ahead of time.
        tap(app.tabBars.buttons["Home"], "the Home tab")
        keep("home-day-one")
        let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start '")).firstMatch
        tap(start, "Start on the Today card")

        // One working set: a first lift has no weight yet, so the keypad asks.
        keep("workout-open")
        let check = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
        tap(check, "the first set's check")
        if app.buttons["Delete"].waitForExistence(timeout: 3) {
            keep("keypad")
            for digit in ["9", "5"] { app.buttons[digit].firstMatch.tap() }
            let log = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
            tap(log, "Log on the keypad")
        }
        keep("set-logged")

        // Finish: sets left unlogged ask first; the summary closes with Done.
        tap(app.navigationBars.buttons["Finish"], "Finish")
        let finishAndSave = app.buttons["Finish and save"]
        if finishAndSave.waitForExistence(timeout: 3) { finishAndSave.tap() }
        keep("workout-complete")
        tap(app.buttons["Done"], "Done on the summary")

        // History shows the day just trained.
        tap(app.tabBars.buttons["History"], "the History tab")
        keep("history-day-one")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Nothing logged'")).firstMatch.exists,
            "History still reads empty after the first workout")
    }

    /// Waits for `element`, then taps it; fails naming what was missing.
    @MainActor private func tap(_ element: XCUIElement, _ what: String) {
        guard element.waitForExistence(timeout: 10) else {
            keep("missing-\(what)")
            XCTFail("Couldn't find \(what)")
            return
        }
        element.tap()
    }

    @MainActor private func keep(_ name: String) {
        Launch.settle(0.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
