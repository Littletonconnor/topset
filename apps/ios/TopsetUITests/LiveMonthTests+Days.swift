import XCTest

/// What most days hold: signing up once, training when Today says so, looking
/// at the other tabs, and answering what waits on the lifter.
extension LiveMonthTests {
    @MainActor func signUp(_ phone: MonthPhone) {
        phone.keep("welcome")
        phone.tap("Continue with email")
        phone.app.typeText("sam@example.com")
        phone.tap("Send code")
        Launch.settle(2)
        phone.app.typeText("123456")
        Launch.settle(3)
        phone.keep("about-you")
        phone.tap("Muscle")
        phone.tap("1–3 years", below: true)
        phone.tap("Continue")
        Launch.settle(1)
        phone.tap("Find my program")
        phone.tap("Muscle all over")
        phone.tap("4 days")
        phone.keepPage("program")
        phone.tap("Start ")
        Launch.settle(2)
        phone.keep("program-started")
        phone.tap("Today")
    }

    /// Trains when Today has a workout for today; a rest day's "now" is left alone.
    @MainActor func train(
        _ phone: MonthPhone, _ how: MonthPhone.Training = .init(), opening: Bool = false
    ) {
        let start = phone.look().nodes.last { $0.kind == .button && $0.label.hasPrefix("Start ") }
        guard let start, !start.label.hasSuffix(" now") else {
            phone.log("nothing to start today: \(start?.label ?? "no Start")")
            return
        }
        phone.log("starts \(start.label)")
        phone.tap(at: start.point)
        Launch.settle(2)
        phone.keep("workout")
        if opening {
            phone.scrollDown()
            phone.keep("workout-lower")
            phone.scrollUp(1)
        }
        if !phone.train(how) { phone.keep("gave-up") }
        phone.keep("workout-end")
        phone.finish(how)
    }

    /// The other tabs, top to bottom.
    @MainActor func lookAround(_ phone: MonthPhone) {
        for tab in ["Train", "History", "You"] {
            guard phone.tap(tab, within: 4) else { continue }
            Launch.settle(1)
            phone.keepPage(tab.lowercased(), screens: 4)
        }
    }

    /// Opens a row waiting on Today, keeps what it opens and does what its button says.
    @MainActor func openWaiting(_ phone: MonthPhone, _ title: String) {
        phone.tap("Show ", within: 1, optional: true)
        guard phone.tap(title, within: 2, optional: true) else { return }
        Launch.settle(1)
        phone.keepPage("waiting-\(TourCamera.slug(title))", screens: 3)
        for name in ["Bring it back", "Close", "Done", "Back"] where phone.look().button(name) != nil {
            phone.tap(name, within: 1)
            break
        }
        Launch.settle(1)
        phone.scrollUp()
    }
}
