import XCTest

/// A friend opened from You › Friends, then one of their lifts: the lift opens
/// on top, and Back returns to the friend. The lift once opened underneath the
/// friend's page, so each tap buried another. `pnpm ios:journey` runs this.
final class FriendPagesTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testLiftOpensOverTheFriend() {
        let app = Launch.app(Launch.Options(screen: "you", seed: "friends"))
        tap("Friends", in: app)
        tap("Riley Chen", in: app)
        let challenge = app.buttons["Challenge Riley"].firstMatch
        XCTAssertTrue(challenge.waitForExistence(timeout: 5), "Riley's page didn't open")

        tap("Barbell Bench Press", in: app)
        let guide = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'How to do it'")).firstMatch
        XCTAssertTrue(guide.waitForExistence(timeout: 5), "Riley's bench press didn't open")
        Launch.settle(1)
        XCTAssertTrue(guide.isHittable, "Riley's page covers the lift")
        XCTAssertFalse(challenge.exists && challenge.isHittable, "Riley's page is still on top")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(challenge.waitForExistence(timeout: 5), "Back from the lift didn't return to Riley")
        Launch.settle(1)
        XCTAssertTrue(challenge.isHittable, "Back from the lift didn't return to Riley")
    }

    /// Taps the row that starts with `label`, scrolling down to it first.
    @MainActor private func tap(_ label: String, in app: XCUIApplication) {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        _ = row.waitForExistence(timeout: 10)
        for _ in 0..<4 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists && row.isHittable, "Nothing to tap called \(label)")
        row.tap()
    }
}
