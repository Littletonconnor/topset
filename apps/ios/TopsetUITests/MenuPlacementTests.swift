import XCTest

/// Every ⋯ menu opens from its button, down into the screen it belongs to,
/// and the question a menu item asks is drawn from that same ⋯. A menu in a
/// half-height sheet once opened upward, out of the sheet and over the
/// screen behind it. `pnpm ios:journey` runs it; a screenshot is kept of each
/// menu and dialog open.
final class MenuPlacementTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    /// A past workout's sheet: its ⋯ sits in the sheet's own bar.
    @MainActor func testPastWorkoutMenu() {
        let app = Launch.app(Launch.Options(screen: "history-day"))
        let more = app.buttons["More"].firstMatch
        let item = app.buttons["Delete workout"].firstMatch
        checkMenu(app, button: more, item: item, name: "history-day")
        item.tap()
        keep(app, "history-day-delete")
    }

    /// A program's ⋯ in the navigation bar.
    @MainActor func testProgramMenu() {
        let app = Launch.app(Launch.Options(screen: "programs-program"))
        let more = app.navigationBars.buttons["More"].firstMatch
        checkMenu(app, button: more, item: app.buttons["Copy into a new program"].firstMatch, name: "program")
    }

    /// Home's ⋯ beside the title, on a day with a workout to shorten.
    @MainActor func testHomeMenu() {
        let app = Launch.app(Launch.Options(screen: "home-short"))
        checkMenu(
            app, button: app.buttons["More"].firstMatch, item: app.buttons["Short on time"].firstMatch, name: "home")
    }

    /// The live workout's ⋯ beside the lift's name, and Remove's question.
    @MainActor func testLiftMenu() {
        let app = Launch.app(Launch.Options(screen: "workout"))
        let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'More for'")).firstMatch
        let item = app.buttons["Remove"].firstMatch
        checkMenu(app, button: more, item: item, name: "lift")
        item.tap()
        keep(app, "lift-remove")
    }

    /// Taps `button`, then checks the menu came down from it: `item` starts
    /// no higher than the button's top (iOS 26 grows a menu out of its
    /// button, so they overlap) and lies inside the window.
    @MainActor private func checkMenu(_ app: XCUIApplication, button: XCUIElement, item: XCUIElement, name: String) {
        guard button.waitForExistence(timeout: 15) else {
            keep(app, "\(name)-missing")
            XCTFail("\(name): no ⋯ button")
            return
        }
        let anchor = button.frame
        button.tap()
        guard item.waitForExistence(timeout: 5) else {
            keep(app, "\(name)-no-menu")
            XCTFail("\(name): the menu did not open")
            return
        }
        keep(app, "\(name)-menu")
        XCTAssertGreaterThanOrEqual(
            item.frame.minY, anchor.minY - 8,
            "\(name): the menu opened upward, away from its ⋯ (item at \(item.frame), ⋯ at \(anchor))")
        XCTAssertTrue(
            app.windows.firstMatch.frame.contains(item.frame), "\(name): the menu runs off the screen")
    }

    @MainActor private func keep(_ app: XCUIApplication, _ name: String) {
        Launch.settle(0.8)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
