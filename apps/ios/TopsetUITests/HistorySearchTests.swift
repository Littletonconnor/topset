import XCTest

/// History's search field trades places with the tab bar: hidden behind it
/// once, and covered by the shrunken bar another time, it could not be
/// tapped. `pnpm ios:journey` runs this, and so does the fourth `flows`
/// shard, which keeps the photos.
final class HistorySearchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// The App Store lifter has more lifts than fit on one screen.
    @MainActor func testSearchTradesPlacesWithTheTabBar() {
        let app = Launch.app(Launch.Options(screen: "history", seed: "store"))
        let camera = TourCamera(test: self)
        let field = app.searchFields["Search your lifts"].firstMatch
        let programs = app.tabBars.buttons["Programs"].firstMatch
        XCTAssertTrue(programs.waitForExistence(timeout: 10), "History opened without its tab bar")
        camera.keep(app, "history-search__1-top")

        app.swipeUp(velocity: .slow)
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Scrolling down brought no search field")
        camera.keep(app, "history-search__2-scrolled")
        XCTAssertTrue(field.isHittable, "The search field can't be tapped")
        XCTAssertGreaterThan(field.frame.minX, 76, "The shrunken tab bar covers the start of the search field")

        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        camera.keep(app, "history-search__3-back-at-top")
        XCTAssertTrue(programs.isHittable, "The top of the page didn't bring the tab bar back")

        app.swipeUp(velocity: .slow)
        field.tap()
        field.typeText("squat")
        camera.keep(app, "history-search__4-searching")
        let squat = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Back Squat'")).firstMatch
        let bench = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Barbell Bench Press'")).firstMatch
        XCTAssertTrue(squat.exists, "The search found no squat")
        XCTAssertFalse(bench.exists, "The search kept a lift that doesn't match")
        squat.tap()
        camera.keep(app, "history-search__5-lift-from-search")
    }
}
