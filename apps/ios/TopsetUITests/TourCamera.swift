import XCTest

/// Keeps what the tour sees at each stop: the whole screen, system alerts
/// included, and the list of its words and controls, both named after the
/// stop, which `scripts/xcode.sh flows` prints into the CI log.
@MainActor
struct TourCamera {
    let test: XCTestCase

    /// Keeps the screen as `name`, such as `home__p0-start-upper`.
    func keep(_ app: XCUIApplication, _ name: String) {
        Launch.settle(1.2)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "tour__\(name)"
        shot.lifetime = .keepAlways
        test.add(shot)
        let words = XCTAttachment(string: TourTarget.describe(app))
        words.name = "tour__\(name)__words"
        words.lifetime = .keepAlways
        test.add(words)
        dismissSystemAlert()
    }

    /// Says no to a permission alert from SpringBoard, so the next launch
    /// opens clear of it.
    func dismissSystemAlert() {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.exists else { return }
        for name in ["Don’t Allow", "Don't Allow", "Cancel", "OK"] where alert.buttons[name].exists {
            alert.buttons[name].tap()
            return
        }
    }

    /// A stop's name from what was tapped: lower case, dashes, short.
    static func slug(_ text: String) -> String {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }
        let slug = words.joined(separator: "-")
        return slug.isEmpty ? "unnamed" : String(slug.prefix(36))
    }
}
