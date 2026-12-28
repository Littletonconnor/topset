import XCTest

/// Photographs the app for the design canvas: every screen the tour opens,
/// scrolled through, and every screen one tap away from it, each from a fresh
/// launch of the same lifter. `pnpm ios:flows` runs it; `scripts/xcode.sh
/// flows` prints each stop's screenshot and words into the CI log. It never
/// fails on what it finds: it is a camera, not a check.
final class FlowTourTests: XCTestCase {
    /// Most screens' worth of scrolling kept per start.
    private let maxPages = 5
    /// Most taps tried from one start.
    private let maxTaps = 22

    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testSignedOut() { Tour.signedOut.forEach(crawl) }
    @MainActor func testSetup() { Tour.setup.forEach(crawl) }
    @MainActor func testToday() { Tour.today.forEach(crawl) }
    @MainActor func testWorkout() { Tour.workout.forEach(crawl) }
    @MainActor func testPrograms() { Tour.programs.forEach(crawl) }
    @MainActor func testHistory() { Tour.history.forEach(crawl) }
    @MainActor func testYou() { Tour.you.forEach(crawl) }
    @MainActor func testGuide() { Tour.guide.forEach(crawl) }
    @MainActor func testStates() { Tour.states.forEach(crawl) }
    @MainActor func testLooks() { Tour.looks.forEach(crawl) }
    @MainActor func testFriends() { Tour.friends.forEach(crawl) }
    @MainActor func testDark() { Tour.dark.forEach(crawl) }
    @MainActor func testLargestText() { Tour.largestText.forEach(crawl) }
    @MainActor func testWide() { Tour.wide.forEach(crawl) }
    @MainActor func testDeep() { Tour.deep.forEach(crawl) }

    /// Keeps `start` page by page, then relaunches onto it once per thing
    /// that can be tapped there and keeps what that tap opens.
    @MainActor private func crawl(_ start: Tour.Start) {
        let camera = TourCamera(test: self)
        let pages = scrollThrough(start, camera: camera)
        var tapped: Set<String> = []
        for (index, targets) in pages.enumerated() {
            for target in targets
            where start.taps && tapped.count < maxTaps && tapped.insert(target.key).inserted {
                let app = open(start)
                for _ in 0..<index { scroll(app) }
                app.coordinate(withNormalizedOffset: .zero)
                    .withOffset(CGVector(dx: target.point.x, dy: target.point.y)).tap()
                camera.keep(app, "\(start.name)__p\(index)-\(target.kind)-\(TourCamera.slug(target.label))")
            }
        }
    }

    /// Keeps each screenful of `start` until scrolling shows nothing new,
    /// and returns what can be tapped on each.
    @MainActor private func scrollThrough(_ start: Tour.Start, camera: TourCamera) -> [[TourTarget]] {
        let app = open(start)
        var pages: [[TourTarget]] = []
        var last = ""
        for index in 0..<(start.pages ?? maxPages) {
            if index > 0 { scroll(app) }
            let signature = TourTarget.signature(app)
            if index > 0, signature == last { break }
            last = signature
            camera.keep(app, "\(start.name)__page\(index)")
            pages.append(TourTarget.all(in: app))
        }
        return pages
    }

    /// A fresh launch of the seeded lifter onto `start`.
    @MainActor private func open(_ start: Tour.Start) -> XCUIApplication {
        let app = Launch.app(
            Launch.Options(
                screen: start.screen, seeded: start.seeded, seed: start.seed, appearance: start.appearance,
                textSize: start.textSize))
        Launch.settle(1.5)
        TourCamera(test: self).dismissSystemAlert()
        for name in start.path {
            guard let button = find(name, in: app) else { break }
            button.tap()
            Launch.settle(1)
        }
        return app
    }

    /// The button that starts with `label`, scrolled to: a list makes its rows only as they come near,
    /// and the largest text puts some many screens down. One that opens with a comma is looked for inside the
    /// label: ", Upper A" is that day whichever weekday it falls on.
    @MainActor func find(_ label: String, in app: XCUIApplication) -> XCUIElement? {
        let match = label.hasPrefix(",") ? "label CONTAINS %@" : "label BEGINSWITH %@"
        let button = app.buttons.matching(NSPredicate(format: match, label)).firstMatch
        _ = button.waitForExistence(timeout: 6)
        for _ in 0..<16 where !button.exists || !button.isHittable { scroll(app) }
        return button.exists && button.isHittable ? button : nil
    }

    /// Scrolls up by half a screen and holds, so it stops where it was
    /// dragged and a relaunch scrolled the same way lands on the same spot.
    @MainActor private func scroll(_ app: XCUIApplication) {
        let window = app.windows.firstMatch
        let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
    }
}
