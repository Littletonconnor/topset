import XCTest

/// A new lifter's first day with no AI connected, tapped through the way a
/// person would: the two required questions, every setup step, Find my
/// program, the guide's practice pages, the first workout with one set logged, and History showing it. It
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
        // The Health and notification screens lead to iOS's own prompts, where
        // a person often says no.
        for step in ["health", "notifications"] {
            keep(app, step)
            tap(app, app.buttons["Continue"], "Continue on \(step)")
            declineSystemPrompt(app)
        }
        // Back to a primer already answered: Continue still leads on.
        tap(app, app.navigationBars.buttons.firstMatch, "Back on Connect your AI")
        tap(app, app.buttons["Continue"], "Continue on notifications again")
        keep(app, "connect-ai")
        tap(app, app.buttons["Not now"], "Not now on Connect your AI")
        keep(app, "import")
        tap(app, app.buttons["Not now"], "Not now on import")

        // The first program: one question, since setup knows the days.
        keep(app, "first-program")
        tap(app, app.staticTexts["Find my program"].firstMatch, "Find my program")
        goThroughTheGuide(app)
        tap(app, app.staticTexts["Muscle all over"].firstMatch, "Muscle all over")
        keep(app, "ready-program")
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start '")).firstMatch
        tap(app, save, "Start on the program")

        // Home's Today card starts the first day, today or ahead of time.
        tap(app, app.tabBars.buttons["Today"], "the Today tab")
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

    /// The guide opens once, before the first look at Today: log the practice
    /// set, then Next on every page. Its last button goes on to what setup asked for.
    @MainActor private func goThroughTheGuide(_ app: XCUIApplication) {
        let next = app.buttons["guide-next"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 10), "The guide didn't open after setup")
        XCTAssertTrue(app.buttons["guide-leave"].firstMatch.exists, "The guide has no Skip")
        let check = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
        tap(app, check, "the practice set's check")
        for page in ["log", "rate", "weight", "swap", "challenge", "today"] {
            Launch.settle(1)
            keep(app, "guide-\(page)")
            tap(app, next, "Next on the guide's \(page) page")
        }
        XCTAssertTrue(next.waitForNonExistence(timeout: 5), "The guide stayed after its last page")
    }

    /// Says no to iOS's prompt: Health's sheet shows in the app, the
    /// notifications alert over it from SpringBoard.
    @MainActor private func declineSystemPrompt(_ app: XCUIApplication) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for name in ["Don’t Allow", "Don't Allow"] {
            for button in [app.buttons[name], springboard.buttons[name]] where button.waitForExistence(timeout: 3) {
                button.tap()
                return
            }
        }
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
