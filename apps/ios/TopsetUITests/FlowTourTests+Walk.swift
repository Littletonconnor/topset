import CoreLocation
import XCTest

/// A walk with friends, from a challenge to its summary, with the simulator's
/// location moving so there is distance to show.
extension FlowTourTests {
    @MainActor func testFriendsWalkFlow() {
        let camera = TourCamera(test: self)
        let name = "flow-friends-walk"
        walk(to: 0)
        let app = Launch.app(Launch.Options(screen: "home", seed: "friends"))
        for (step, label) in ["Friends", "You’re 1.3 mi ahead", "Start", "Outdoor walk"].enumerated() {
            guard let button = find(label, in: app) else {
                return camera.keep(app, "\(name)__missing-\(TourCamera.slug(label))")
            }
            button.tap()
            Launch.settle(1)
            if step == 2 { camera.keep(app, "\(name)__01-start") }
        }
        allowLocation()
        // The 3-2-1, then a few metres a second, as a walk goes.
        Launch.settle(4)
        for second in 1...40 {
            walk(to: Double(second) * 3)
            Launch.settle(1)
            if second == 12 { camera.keep(app, "\(name)__02-under-way") }
        }
        camera.keep(app, "\(name)__03-further")
        turnPicture(in: app, by: -1)
        camera.keep(app, "\(name)__04-trail")
        turnPicture(in: app, by: -1)
        camera.keep(app, "\(name)__05-map")
        turnPicture(in: app, by: 1)
        for (label, kept) in [("Pause", "06-paused"), ("End", "07-end-asks"), ("Save", "08-saved")] {
            let button = app.buttons[label].firstMatch
            guard button.waitForExistence(timeout: 6), button.isHittable else {
                return camera.keep(app, "\(name)__missing-\(TourCamera.slug(label))")
            }
            button.tap()
            camera.keep(app, "\(name)__\(kept)")
        }
        app.swipeUp()
        camera.keep(app, "\(name)__09-summary-below")
    }

    /// Puts the simulator `metres` north of where the walk starts.
    @MainActor private func walk(to metres: Double) {
        let spot = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 37.7694 + metres / 111_000, longitude: -122.4862),
            altitude: 60, horizontalAccuracy: 5, verticalAccuracy: 5, timestamp: .now)
        XCUIDevice.shared.location = XCUILocation(location: spot)
    }

    /// A swipe across the picture over the figures: left (-1) for the next, right (1) for the one before.
    @MainActor private func turnPicture(in app: XCUIApplication, by way: Double) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5 - 0.35 * way, dy: 0.3))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5 + 0.35 * way, dy: 0.3))
        from.press(forDuration: 0.05, thenDragTo: end)
        Launch.settle(1)
    }

    /// Says yes to the location question, which every other flow says no to.
    @MainActor private func allowLocation() {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.waitForExistence(timeout: 8) else { return }
        let allow = alert.buttons["Allow While Using App"]
        if allow.exists { allow.tap() }
    }
}
