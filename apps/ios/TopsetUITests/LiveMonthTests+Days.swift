import XCTest

/// What most days hold: signing up once, training when Today says so, looking
/// at the other tabs, and answering what waits on the lifter.
extension LiveMonthTests {
    /// Signs in with an email code, then finds and starts a program from Today. False when it never reached Today.
    @MainActor func signUp(_ phone: MonthPhone) -> Bool {
        phone.keep("welcome")
        phone.tap("Continue with email")
        phone.enter("sam@example.com")
        // iOS teaches sliding over the letters the first time its keyboard shows.
        phone.tap("Send code")
        // A busy Mac's first request can take longer than the app waits; a person tries again.
        for _ in 0..<3 where !phone.waitFor("Enter the 6-digit code", optional: true) {
            phone.tap("Try again", optional: true)
        }
        guard phone.waitFor("Enter the 6-digit code", within: 1) else { return false }
        Launch.settle(1.5)
        phone.enter("123456")
        guard phone.waitFor("Find my program") else { return false }
        phone.keep("signed-up")
        phone.tap("Find my program")
        phone.tap("Muscle all over")
        phone.tap("1–3 years")
        phone.tap("4 days")
        phone.keepPage("program")
        phone.tap("Start ")
        Launch.settle(2)
        phone.keep("program-started")
        return phone.goTo("Today")
    }

    /// Trains when Today has a workout for today; a rest day's "now" is left alone.
    @MainActor func train(
        _ phone: MonthPhone, _ how: MonthPhone.Training = .init(), opening: Bool = false
    ) {
        if phone.backToWorkout() {
            phone.log("goes back to the workout left open")
            phone.train(how)
            return phone.finish(how)
        }
        let start = phone.look().nodes.last { $0.kind == .button && $0.label.hasPrefix("Start ") }
        guard let start, !start.label.hasSuffix(" now") else {
            phone.log("nothing to start today: \(start?.label ?? "no Start")")
            return
        }
        phone.log("starts \(start.label)")
        phone.press(phone.uncovered(start))
        phone.waitForWorkout()
        phone.keep("workout")
        if opening {
            phone.scrollDown()
            phone.keep("workout-lower")
            // At the top, a pull puts the workout away; the bar above the tabs brings it back.
            phone.scrollUp(2)
            Launch.settle(1.5)
            phone.keep("workout-pulled-down")
            if !phone.backToWorkout() {
                phone.problem("no way back to the workout", keeping: "no-way-back")
            }
        }
        phone.train(how)
        phone.keep("workout-end")
        phone.finish(how)
    }

    /// The other tabs, top to bottom.
    @MainActor func lookAround(_ phone: MonthPhone) {
        for tab in ["Train", "History", "You"] {
            guard phone.goTo(tab, within: 4) else { continue }
            Launch.settle(1)
            phone.keepPage(tab.lowercased(), screens: 4)
        }
    }

    /// Opens a row waiting on Today, keeps what it opens and does what its button says.
    /// `optional` is for a row that how the month went decides.
    @MainActor func openWaiting(_ phone: MonthPhone, _ title: String, optional: Bool = false) {
        defer { phone.scrollUp() }
        guard let row = phone.find({ $0.label.contains(title) }) else {
            guard !optional else { return phone.log("nothing waiting: \(title)") }
            return phone.problem("“\(title)” isn’t waiting on Today", keeping: "missing-\(TourCamera.slug(title))")
        }
        open(phone, row, title)
    }

    /// Answers a question waiting on Today, whose buttons sit under its words. The words aren't a button.
    @MainActor func answerWaiting(_ phone: MonthPhone, _ question: String, with answer: String) {
        defer { phone.scrollUp() }
        for _ in 0..<6 {
            let nodes = phone.look().nodes
            if let words = nodes.last(where: { $0.label.contains(question) }),
                let button = nodes.first(where: {
                    $0.kind == .button && $0.label == answer && $0.point.y > words.point.y
                })
            {
                return open(phone, phone.uncovered(button), question)
            }
            phone.scrollDown()
        }
        phone.problem("“\(question)” isn’t waiting on Today", keeping: "missing-\(TourCamera.slug(question))")
    }

    @MainActor private func open(_ phone: MonthPhone, _ row: MonthScreen.Node, _ title: String) {
        phone.press(row)
        phone.keepPage("waiting-\(TourCamera.slug(title))", screens: 3, back: false)
        for name in ["Bring it back", "Close", "Done", "Back"] where phone.look().button(name) != nil {
            phone.tap(name, within: 1)
            break
        }
        Launch.settle(1)
    }
}
