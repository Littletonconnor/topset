import XCTest

/// Four weeks in Topset, lived in the real app against the real server: a new
/// lifter signs in, finds a program and trains, with a missed day, a sore
/// shoulder, long runs, days with no signal and bad signal, a workout iOS ends
/// halfway, a short day and a trip. It keeps a picture and the words of every
/// screen a lifter would see that day, and compares what they logged with what
/// the server holds. No AI until the last days, when one sends a coach's program.
/// A step that isn't there, a tap that does nothing or a workout the server never
/// got fails it, but only at the end, so one play names everything wrong.
/// `scripts/xcode.sh month` runs it with its server and its clock, and
/// .github/workflows/month.yml plays it every Sunday night.
final class LiveMonthTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testAMonth() throws {
        let phone = try XCTUnwrap(MonthPhone(), "Run it with scripts/xcode.sh month")
        guard firstWeek(phone) else {
            return XCTFail("Setup never reached Today\n" + phone.problems.joined(separator: "\n"))
        }
        phone.compareWithServer()
        secondWeek(phone)
        phone.compareWithServer()
        thirdWeek(phone)
        phone.compareWithServer()
        fourthWeek(phone)
        phone.compareWithServer()
        phone.log(phone.server("coach"))
        coachProgram(phone)
        phone.compareWithServer()
        if !phone.problems.isEmpty { XCTFail(phone.problems.joined(separator: "\n")) }
    }

    // MARK: The weeks

    @MainActor private func firstWeek(_ phone: MonthPhone) -> Bool {
        phone.signal = .good
        phone.go(to: 1, at: 17, 30)
        phone.launch(fresh: true)
        guard signUp(phone) else { return false }
        phone.keepPage("today-first")
        train(phone, .init(leaveSets: 0), opening: true)
        phone.keepPage("today-after")

        phone.signal = .bad
        phone.day(2, at: 18) { train(phone, .init(addsRPE: true)) }
        phone.day(3, at: 8, launching: false) { lookAround(phone) }
        phone.day(4, at: 18, launching: false) { train(phone) }
        phone.signal = .good
        phone.day(5, at: 17) { train(phone, .init(leaveSets: 3)) }
        phone.day(6, at: 10, launching: false) {}
        phone.day(7, at: 11) { addRun(phone, miles: "4", time: "4000") }
        return true
    }

    @MainActor private func secondWeek(_ phone: MonthPhone) {
        phone.day(8, at: 17, launching: false) {
            openWaiting(phone, "How week")
            train(phone)
        }
        phone.signal = .none
        phone.day(9, at: 18) { train(phone) }
        phone.day(10, at: 7, launching: false) { addRun(phone, miles: "3", time: "3000") }
        phone.signal = .good
        // Day 11's workout is missed: the app isn't opened at all.
        phone.day(12, at: 17) {
            fixMissed(phone)
            train(phone)
        }
        phone.day(13, at: 10, launching: false) { train(phone) }
        phone.day(14, at: 9) { addRun(phone, miles: "5", time: "5000") }
    }

    @MainActor private func thirdWeek(_ phone: MonthPhone) {
        phone.day(15, at: 7) {
            openWaiting(phone, "How week")
            train(phone)
        }
        phone.go(to: 15, at: 19)
        phone.reopen()
        addRun(phone, miles: "9", time: "13000")
        phone.keepPage("today-long-run")
        restLegs(phone)
        phone.day(16, at: 18) { train(phone) }
        phone.signal = .none
        // Legs, moved a day off the long run.
        phone.day(17, at: 18, launching: false) { train(phone) }
        phone.day(18, at: 18) { train(phone, .init(at: ("", { self.hurts(phone) }))) }
        // iOS ends the app mid-workout, still with no signal.
        phone.day(19, at: 18) { train(phone, .init(after: (5, { self.endedByIOS(phone) }))) }
        phone.signal = .bad
        phone.day(20, at: 12, launching: false) { lookAround(phone) }
        phone.day(21, at: 9) { addRun(phone, miles: "10", time: "14000") }
    }

    @MainActor private func fourthWeek(_ phone: MonthPhone) {
        phone.signal = .good
        phone.day(22, at: 18) {
            // One of them: a lift stuck for weeks takes the place of how the week went.
            openWaiting(phone, "How week", optional: true)
            openWaiting(phone, "needs more sets", optional: true)
            shortOnTime(phone)
            train(phone, .init(lastSetReps: 4))
        }
        // Days 23 to 25 are a trip: nothing opened.
        phone.day(26, at: 17) {
            fixMissed(phone)
            train(phone)
        }
        phone.day(27, at: 10, launching: false) {
            openWaiting(phone, "feeling better")
            openWaiting(phone, "needs more sets", optional: true)
            lookAround(phone)
        }
        phone.day(28, at: 10) { addRun(phone, miles: "4", time: "3900", pace: "9:45") }
    }

    /// An AI sends the coach's program; the lifter reviews, accepts and starts it.
    @MainActor private func coachProgram(_ phone: MonthPhone) {
        phone.go(to: 28, at: 19)
        phone.launch()
        Launch.settle(4)
        phone.keepPage("today-draft")
        if let review = phone.find({ $0.label == "Review" }) {
            phone.press(review)
            Launch.settle(1)
            // Pulled at its top, the sheet would close.
            phone.keepPage("review", screens: 6, back: false)
            phone.tap("Accept")
            Launch.settle(1.5)
            phone.keep("accepted")
            phone.tap("Accept", within: 2, optional: true)
            phone.tap("Close", within: 2, optional: true)
        } else {
            phone.problem("the coach’s program never reached Today", keeping: "missing-review")
        }
        phone.day(29, at: 17) {
            openWaiting(phone, "How week", optional: true)
            openWaiting(phone, "What’s next", optional: true)
            lookAround(phone)
            phone.goTo("Today", within: 2)
            train(phone, opening: true)
        }
    }
}
