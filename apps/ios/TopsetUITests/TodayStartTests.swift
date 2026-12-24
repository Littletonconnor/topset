import XCTest

/// Today's one blue button is in view the moment Today opens: above the tab
/// bar, tappable, with no scrolling. How last week went and an AI's draft above
/// Today's card once pushed Start under the tab bar. `pnpm ios:journey` runs
/// it, and so does the first `flows` shard.
final class TodayStartTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Three weeks in, with how last week went and Claude's draft of the next program waiting.
    @MainActor func testStartInViewWithLastWeekAndDraft() {
        checkStart(seed: "week3")
    }

    /// The program's first day, nothing logged yet.
    @MainActor func testStartInViewOnFirstDay() {
        checkStart(seed: "first-day")
    }

    @MainActor private func checkStart(seed: String) {
        let app = Launch.app(Launch.Options(screen: "home", seed: seed))
        let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start '")).firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 10), "Today has no Start button (\(seed))")
        keep(app, "today-\(seed)")
        XCTAssertTrue(start.isHittable, "Start isn't tappable on Today (\(seed))")
        let tabBar = app.tabBars.firstMatch
        if tabBar.exists {
            XCTAssertLessThanOrEqual(
                start.frame.maxY, tabBar.frame.minY, "Start runs under the tab bar on Today (\(seed))")
        }
        XCTAssertLessThanOrEqual(
            start.frame.maxY, app.windows.firstMatch.frame.maxY, "Start runs off the screen on Today (\(seed))")
    }

    @MainActor private func keep(_ app: XCUIApplication, _ name: String) {
        Launch.settle(0.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
