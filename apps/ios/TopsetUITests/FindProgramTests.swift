import XCTest

/// Find my program ends on a program. Its last page once opened empty, with only
/// Back on it. `pnpm ios:journey` runs it, and so does the second `flows` shard.
final class FindProgramTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor func testAnswersOpenAProgramAndItsDay() {
        let app = Launch.app(Launch.Options(screen: "programs-find"))
        for answer in ["Muscle all over", "4 days"] {
            let button = starting(answer, in: app)
            XCTAssertTrue(button.waitForExistence(timeout: 10), "No \(answer) to pick")
            button.tap()
        }
        XCTAssertTrue(
            app.staticTexts["Why it fits you"].waitForExistence(timeout: 10), "The program's page opened empty")
        // Day 1 is today on a day this lifter trains, else Monday.
        let day = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", Upper A")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 5), "The program shows no days")
        for _ in 0..<4 where !day.isHittable { app.swipeUp() }
        day.tap()
        let hint = app.staticTexts["Tap a lift to swap it."]
        _ = hint.waitForExistence(timeout: 5)
        for _ in 0..<6 where !hint.exists { app.swipeUp() }
        XCTAssertTrue(hint.exists, "The day's page opened empty")
    }

    @MainActor func testAProgramOnAShelfOpens() {
        let app = Launch.app(Launch.Options(screen: "programs-ready"))
        let program = starting("Muscle All Over", in: app)
        XCTAssertTrue(program.waitForExistence(timeout: 10), "The shelves opened empty")
        program.tap()
        XCTAssertTrue(
            app.staticTexts["Why it fits you"].waitForExistence(timeout: 10), "The program's page opened empty")
    }

    @MainActor private func starting(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }
}
