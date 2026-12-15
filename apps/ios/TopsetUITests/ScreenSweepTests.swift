import XCTest

/// Opens every screen in light and dark, at the default and the largest
/// text size, runs Apple's accessibility audit on each and keeps a
/// screenshot of each. `pnpm ios:sweep` runs it; `scripts/xcode.sh sweep`
/// then fails the run on SwiftUI runtime warnings in the app's log.
final class ScreenSweepTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testLightDefaultText() {
        sweep(appearance: "light", textSize: nil)
    }

    @MainActor func testDarkDefaultText() {
        sweep(appearance: "dark", textSize: nil)
    }

    @MainActor func testLightLargestText() {
        sweep(appearance: "light", textSize: Launch.largestText)
    }

    @MainActor func testDarkLargestText() {
        sweep(appearance: "dark", textSize: Launch.largestText)
    }

    @MainActor private func sweep(appearance: String, textSize: String?) {
        let screens =
            Screens.signedOut.map { (name: $0, seeded: false) } + Screens.seeded.map { (name: $0, seeded: true) }
        for screen in screens {
            let options = Launch.Options(
                screen: screen.name == "welcome" ? nil : screen.name, seeded: screen.seeded,
                appearance: appearance, textSize: textSize)
            let app = Launch.app(options)
            Launch.settle(2)
            let size = textSize == nil ? "default" : "largest"
            let name = "\(screen.name)-\(appearance)-\(size)"
            keepScreenshot(of: app, named: name)
            audit(app, screen: "\(screen.name) (\(appearance), \(size) text)", named: name)
            app.terminate()
        }
    }

    @MainActor private func keepScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Every issue on the screen in one failure, so a run lists them all,
    /// and as a text attachment named after the screenshot, which
    /// `scripts/xcode.sh sweep` prints into the CI log beside it.
    @MainActor private func audit(_ app: XCUIApplication, screen: String, named name: String) {
        var issues: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                let element = issue.element.map { "\"\($0.label)\"" } ?? "the screen"
                issues.append("\(issue.compactDescription): \(element)")
                return true
            }
        } catch {
            issues.append("the audit could not run: \(error.localizedDescription)")
        }
        if !issues.isEmpty {
            let attachment = XCTAttachment(string: issues.map { "- \($0)" }.joined(separator: "\n"))
            attachment.name = "\(name)-audit"
            attachment.lifetime = .keepAlways
            add(attachment)
            XCTFail("\(screen): \(issues.count) accessibility issues\n- " + issues.joined(separator: "\n- "))
        }
    }
}
