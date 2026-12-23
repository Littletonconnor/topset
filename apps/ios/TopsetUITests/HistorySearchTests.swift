import XCTest

/// History's search field trades places with the tab bar: hidden behind it
/// once, and covered by the shrunken bar another time, it could not be
/// tapped. `pnpm ios:journey` runs this, and so does the fourth `flows`
/// shard, which keeps the photos.
final class HistorySearchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    /// The App Store lifter has more lifts than fit on one screen.
    @MainActor func testSearchTradesPlacesWithTheTabBar() {
        let app = Launch.app(Launch.Options(screen: "history", seed: "store"))
        let camera = TourCamera(test: self)
        let field = app.searchFields["Search your lifts"].firstMatch
        let programs = app.tabBars.buttons["Programs"].firstMatch
        XCTAssertTrue(programs.waitForExistence(timeout: 10), "History opened without its tab bar")
        camera.keep(app, "history-search__1-top")
        XCTAssertFalse(field.exists && field.isHittable, "Search shows over the whole tab bar")

        app.swipeUp(velocity: .slow)
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Scrolling down brought no search field")
        camera.keep(app, "history-search__2-scrolled")
        XCTAssertTrue(field.isHittable, "The search field can't be tapped")
        XCTAssertGreaterThan(field.frame.minX, 76, "The shrunken tab bar covers the start of the search field")

        field.tap()
        field.typeText("squat")
        camera.keep(app, "history-search__3-searching")
        XCTAssertTrue(app.staticTexts["Back Squat"].firstMatch.exists, "The search found no squat")
        let close = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Cancel', 'close', 'cancel'}"))
        XCTAssertTrue(close.firstMatch.waitForExistence(timeout: 3), "The search can't be closed")
        close.firstMatch.tap()
        camera.keep(app, "history-search__4-closed")

        app.swipeUp(velocity: .slow)
        app.swipeDown(velocity: .slow)
        camera.keep(app, "history-search__5-back-up")
        XCTAssertTrue(programs.isHittable, "Scrolling up didn't bring the tab bar back")
    }

    @MainActor func testTrials() {
        for trial in 0...2 {
            let app = XCUIApplication()
            app.launchArguments = [
                "-TopsetAppearance", "light", "-TopsetFresh", "YES", "-TopsetSeed", "store", "-TopsetScreen",
                "history", "-SearchTrial", "\(trial)",
            ]
            app.launch()
            _ = app.wait(for: .runningForeground, timeout: 30)
            Launch.settle(1.5)
            let camera = TourCamera(test: self)
            let window = app.windows.firstMatch
            func drag(_ from: Double, _ to: Double) {
                window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from)).press(
                    forDuration: 0.05,
                    thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)),
                    withVelocity: .slow, thenHoldForDuration: 0.3)
            }
            camera.keep(app, "trial-\(trial)__1-top")
            drag(0.6, 0.52)
            camera.keep(app, "trial-\(trial)__2-small-scroll")
            drag(0.7, 0.4)
            camera.keep(app, "trial-\(trial)__3-scrolled")
            let system = app.searchFields.firstMatch
            let field = system.exists ? system : app.textFields.firstMatch
            if field.exists { field.tap() }
            camera.keep(app, "trial-\(trial)__4-focused")
            if field.exists, app.keyboards.firstMatch.exists { field.typeText("squat") }
            camera.keep(app, "trial-\(trial)__5-typed")
            for name in ["Close", "Cancel", "close", "cancel"] where app.buttons[name].firstMatch.exists {
                app.buttons[name].firstMatch.tap()
                break
            }
            camera.keep(app, "trial-\(trial)__6-closed")
            drag(0.7, 0.4)
            camera.keep(app, "trial-\(trial)__7-down-again")
            drag(0.4, 0.6)
            camera.keep(app, "trial-\(trial)__8-back-up")
        }
    }
}
