import XCTest

/// The live workout under real taps: one lift of every kind Topset logs, a
/// superset and warm-ups, each logged with its check; then a workout ended
/// mid-set, as iOS or the app switcher does, that opens on the same lift with
/// nothing lost; and one pulled down off the screen. The seeded lifter has no account, so nothing here reaches
/// a server. `pnpm ios:journey` runs it.
final class LiveWorkoutJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testEveryKindOfLift() {
        let app = Launch.app(Launch.Options(seed: "every-kind"))
        let lifts = [
            "Barbell Bench Press", "Barbell Row, Push-Up", "Assisted Dip", "Plank", "Weighted Plank",
            "Farmer's Carry", "Rowing Machine",
        ]
        for lift in lifts {
            let row = tile(app, lift)
            check(app, row.waitForExistence(timeout: 15), "\(lift) isn't in the workout")
            // Each finished lift moves on to the next by itself.
            expect(app, row, "isSelected == true", "\(lift) isn't the lift on screen")
            logAll(app, row, lift)
            keep(app, "logged-\(lift)")
        }
        app.navigationBars.buttons["Finish"].tap()
        let save = app.buttons["Finish and save"]
        if save.waitForExistence(timeout: 3) { save.tap() }
        check(app, app.buttons["Done"].waitForExistence(timeout: 10), "The summary didn't open")
        keep(app, "summary")
    }

    @MainActor func testEndedMidSet() {
        let app = Launch.app(Launch.Options(seed: "every-kind"))
        // Two sets of the superset, out of order, then a weight typed on the next one and not logged.
        let superset = tile(app, "Barbell Row, Push-Up")
        check(app, superset.waitForExistence(timeout: 15), "The superset isn't in the workout")
        superset.tap()
        for count in 1...2 {
            tapCheck(app)
            expect(app, superset, "value BEGINSWITH '\(count) of '", "The superset didn't count set \(count)")
        }
        let weight = hittable(app, "label BEGINSWITH[c] 'lb '")
        check(app, weight != nil, "The next set shows no weight to type over")
        weight?.tap()
        for digit in ["1", "4", "5"] { app.buttons[digit].firstMatch.tap() }
        keep(app, "typed")

        XCUIDevice.shared.press(.home)
        app.terminate()
        let again = Launch.app(Launch.Options(seeded: false, fresh: false))

        let back = tile(again, "Barbell Row, Push-Up")
        check(again, back.waitForExistence(timeout: 15), "The workout didn't open again")
        expect(again, back, "isSelected == true", "It opened on another lift")
        expect(again, back, "value BEGINSWITH '2 of '", "A logged set is gone")
        check(again, hittable(again, "label BEGINSWITH[c] 'lb 145'") != nil, "The typed weight is gone")
        keep(again, "opened-again")
    }

    /// A workout started from Today's card can be pulled down, which calls none
    /// of its own buttons: the bar above the tabs still brings it back.
    @MainActor func testPulledDown() {
        let app = Launch.app(Launch.Options(screen: "home", seed: "first-day"))
        let start = hittable(app, "label BEGINSWITH 'Start '")
        check(app, start != nil, "Today has no Start button")
        start?.tap()
        let minimize = app.buttons["Minimize"]
        check(app, minimize.waitForExistence(timeout: 10), "The workout didn't open")
        Launch.settle(1)
        app.swipeDown(velocity: .fast)
        if minimize.exists, minimize.isHittable { app.swipeDown(velocity: .fast) }
        let bar = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Next ·'")).firstMatch
        check(app, bar.waitForExistence(timeout: 5), "Pulled down, the workout has no way back")
        keep(app, "pulled-down")
        bar.tap()
        check(app, minimize.waitForExistence(timeout: 5), "The bar didn't bring the workout back")
    }

    /// A lift's tile in the strip: its value counts the sets logged.
    @MainActor private func tile(_ app: XCUIApplication, _ lift: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value ENDSWITH 'sets logged'", lift)).firstMatch
    }

    /// Taps the open set's check until the lift's tile, which counts its
    /// working sets, counts them all.
    @MainActor private func logAll(_ app: XCUIApplication, _ tile: XCUIElement, _ lift: String) {
        for _ in 0..<12 {
            let counts = (tile.value as? String ?? "").split(separator: " ")
            guard counts.count > 2, counts[0] != counts[2] else { return }
            let before = logged(app, tile)
            tapCheck(app)
            // A hold's check starts it; its stop square logs it after the lead-in.
            if app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Stop and log set'")).firstMatch
                .waitForExistence(timeout: 1)
            {
                Launch.settle(5)
                tapCheck(app)
            }
            let changed = XCTNSPredicateExpectation(
                predicate: NSPredicate { _, _ in self.logged(app, tile) != before }, object: nil)
            check(
                app, XCTWaiter.wait(for: [changed], timeout: 10) == .completed, "A set of \(lift) didn't log")
        }
        check(app, false, "\(lift) never finished")
    }

    /// What a logged set changes: the tile's count, or for a warm-up only the ticks on the page.
    @MainActor private func logged(_ app: XCUIApplication, _ tile: XCUIElement) -> [String] {
        let ticks = app.buttons.matching(NSPredicate(format: "label == 'Logged. Mark as not done'")).count
        return [tile.value as? String ?? "", "\(ticks)"]
    }

    /// The check on screen: the next page's card can be loaded beside it.
    @MainActor private func tapCheck(_ app: XCUIApplication) {
        let check = hittable(app, "label BEGINSWITH 'Log set' OR label BEGINSWITH 'Stop and log set'")
        self.check(app, check != nil, "No set to log is on screen")
        check?.tap()
    }

    @MainActor private func hittable(_ app: XCUIApplication, _ format: String) -> XCUIElement? {
        let query = app.buttons.matching(NSPredicate(format: format))
        guard query.firstMatch.waitForExistence(timeout: 5) else { return nil }
        return query.allElementsBoundByIndex.first(where: \.isHittable)
    }

    @MainActor private func expect(
        _ app: XCUIApplication, _ element: XCUIElement, _ format: String, _ failure: String
    ) {
        let met = XCTNSPredicateExpectation(predicate: NSPredicate(format: format), object: element)
        check(app, XCTWaiter.wait(for: [met], timeout: 10) == .completed, failure)
    }

    /// Fails with what the screen looked like: CI prints a "missing" picture into its log.
    @MainActor private func check(_ app: XCUIApplication, _ met: Bool, _ failure: String) {
        guard !met else { return }
        keep(app, "live-workout-missing")
        XCTFail(failure)
    }

    @MainActor private func keep(_ app: XCUIApplication, _ name: String) {
        Launch.settle(0.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
