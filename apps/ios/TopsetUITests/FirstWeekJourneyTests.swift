import XCTest

/// A new lifter's first day with no AI connected, tapped through the way a
/// person would: the two required questions, every setup step, Build it for
/// me, the first workout with one set logged, and History showing it. It
/// starts on About you, as sign-in needs a real account. `pnpm ios:journey`
/// runs it; a screenshot is kept at each stop.
final class FirstWeekJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testFirstDayWithoutAI() {
        let app = Launch.app(Launch.Options(screen: "signin-about", seeded: false))

        // About you: a goal and how long they have lifted; the name stays empty.
        tap(app, app.staticTexts["Muscle"].firstMatch, "the muscle goal")
        tap(app, app.buttons["Under a year"], "the Under a year segment")
        keep(app, "about-you")
        tap(app, app.buttons["Continue"], "Continue on About you")

        // Your week, your gym and how weights go up keep what they show.
        for step in ["your-week", "your-gym", "progression"] {
            keep(app, step)
            tap(app, app.buttons["Continue"], "Continue on \(step)")
        }
        // The Health and notification primers wait: a person often says Not now.
        for step in ["health", "notifications"] {
            keep(app, step)
            tap(app, app.buttons["Not now"], "Not now on \(step)")
        }
        keep(app, "connect-ai")
        tap(app, app.navigationBars.buttons["Skip"], "Skip on Connect your AI")
        keep(app, "import")
        tap(app, app.buttons["Not now"], "Not now on import")

        // The first program, built by Topset's own rules.
        keep(app, "first-program")
        tap(app, app.staticTexts["Build it for me"].firstMatch, "Build it for me")
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save and start'")).firstMatch
        keep(app, "built-for-you")
        tap(app, save, "Save and start")

        // Home's Today card starts the first day, today or ahead of time.
        tap(app, app.tabBars.buttons["Home"], "the Home tab")
        keep(app, "home-day-one")
        let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start '")).firstMatch
        tap(app, start, "Start on the Today card")

        // One working set: a first lift has no weight yet, so the keypad asks.
        keep(app, "workout-open")
        let check = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
        tap(app, check, "the first set's check")
        if app.buttons["Delete"].waitForExistence(timeout: 3) {
            keep(app, "keypad")
            for digit in ["9", "5"] { app.buttons[digit].firstMatch.tap() }
            let log = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
            tap(app, log, "Log on the keypad")
        }
        keep(app, "set-logged")

        // Finish: sets left unlogged ask first; the summary closes with Done.
        tap(app, app.navigationBars.buttons["Finish"], "Finish")
        let finishAndSave = app.buttons["Finish and save"]
        if finishAndSave.waitForExistence(timeout: 3) { finishAndSave.tap() }
        keep(app, "workout-complete")
        tap(app, app.buttons["Done"], "Done on the summary")

        // History shows the day just trained.
        tap(app, app.tabBars.buttons["History"], "the History tab")
        keep(app, "history-day-one")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Nothing logged'")).firstMatch.exists,
            "History still reads empty after the first workout")
    }

    /// Waits for `element`, then taps it; fails naming what was missing.
    @MainActor private func tap(_ app: XCUIApplication, _ element: XCUIElement, _ what: String) {
        guard element.waitForExistence(timeout: 10) else {
            keep(app, "missing-\(what)")
            XCTFail("Couldn't find \(what)")
            return
        }
        element.tap()
    }

    @MainActor private func keep(_ app: XCUIApplication, _ name: String) {
        Launch.settle(0.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
