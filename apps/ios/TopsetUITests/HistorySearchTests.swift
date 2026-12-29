import XCTest

/// History's search opens on a page of its own from the top bar, with the keyboard up. Kept in the bottom bar, the
/// field showed through the tab bar in front of it. `pnpm ios:journey` runs this, and so does the fourth `flows`
/// shard, which keeps the photos.
final class HistorySearchTests: XCTestCase {
    override func setUp() {
        // Every photo is kept, whichever step fails.
        continueAfterFailure = true
    }

    @MainActor func testSearchOpensOnItsOwnPage() {
        let app = Launch.app(Launch.Options(screen: "history", seed: "store"))
        let camera = TourCamera(test: self)
        let field = app.searchFields["Search your lifts"].firstMatch
        let open = app.navigationBars.buttons["Search your lifts"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 10), "History has no search button")
        XCTAssertFalse(field.exists, "A search field is behind the tab bar")
        camera.keep(app, "history-search__1-top")

        open.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5), "The search page has no field")
        guard app.keyboards.firstMatch.waitForExistence(timeout: 5) else {
            camera.keep(app, "history-search__2-no-keyboard")
            return XCTFail("The search page opened without the keyboard")
        }
        field.typeText("squat")
        camera.keep(app, "history-search__2-searching")
        let squat = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Back Squat'")).firstMatch
        let bench = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Barbell Bench Press'")).firstMatch
        XCTAssertTrue(squat.waitForExistence(timeout: 5), "The search found no squat")
        XCTAssertFalse(bench.exists, "The search kept a lift that doesn't match")
        squat.tap()
        camera.keep(app, "history-search__3-lift-from-search")
    }
}
