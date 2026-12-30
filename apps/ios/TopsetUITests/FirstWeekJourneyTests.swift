import XCTest

/// A new lifter's first day with no AI connected, tapped through the way a
/// person would: Welcome, Find my program, the first
/// workout with one set logged, iOS's two prompts where they come up, and
/// History showing it. It
/// starts without an account, as sign-in needs a real one. `pnpm ios:journey`
/// runs it; a screenshot is kept at each stop.
final class FirstWeekJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testFirstDayWithoutAI() {
        let app = Launch.app(Launch.Options(seeded: false))

        // Welcome, then Today: nothing is asked before it.
        keep(app, "welcome")
        tap(app, app.buttons["Start without an account"], "Start without an account")
        keep(app, "signed-up")
        tap(app, app.buttons["Find my program"].firstMatch, "Find my program")
        tap(app, app.staticTexts["Muscle all over"].firstMatch, "Muscle all over")
        keep(app, "how-long")
        tap(app, app.staticTexts["Under a year"].firstMatch, "Under a year")
        keep(app, "where-and-how-often")
        let days = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '3 days'")).firstMatch
        tap(app, days, "3 days")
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
        // The first rest is when iOS asks about notifications, and a person often says no.
        declineSystemPrompt(app)
        keep(app, "set-logged")

        // Finish: sets left unlogged ask first; the summary closes with Done.
        tap(app, app.navigationBars.buttons["Finish"], "Finish")
        let finishAndSave = app.buttons["Finish and save"]
        if finishAndSave.waitForExistence(timeout: 3) { finishAndSave.tap() }
        keep(app, "workout-complete")
        tap(app, app.buttons["Done"], "Done on the summary")

        // With a workout to save, Topset asks about Apple Health, once.
        keep(app, "health")
        tap(app, app.buttons["Continue"], "Continue on Apple Health")
        declineSystemPrompt(app)

        // History shows the day just trained.
        tap(app, app.tabBars.buttons["History"], "the History tab")
        keep(app, "history-day-one")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Nothing logged'")).firstMatch.exists,
            "History still reads empty after the first workout")
    }

    /// A lifter already at the rack: Welcome, then a workout to log in.
    @MainActor func testStraightToAWorkout() {
        let app = Launch.app(Launch.Options(seeded: false))
        tap(app, app.buttons["Start without an account"], "Start without an account")
        tap(app, app.buttons["Empty workout"].firstMatch, "Empty workout")
        XCTAssertTrue(
            app.buttons["Search exercises"].waitForExistence(timeout: 10), "The workout didn't open from Today")
        keep(app, "first-empty-workout")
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
