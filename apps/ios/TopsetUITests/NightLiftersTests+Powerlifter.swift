import XCTest

/// Someone six weeks into a build-up who changes their gym to kilograms on the
/// morning they test squat, bench and deadlift, and misses an attempt.
extension NightLiftersTests {
    @MainActor func powerlifter(_ phone: MonthPhone) {
        // What waits on them comes first on Today, so the workout can start below the first screen.
        guard phone.waitFor("Today"), phone.find({ $0.label.hasPrefix("Start max day") }) != nil else {
            return phone.problem("Today has no max day to start", keeping: "no-max-day")
        }
        phone.scrollUp()
        phone.keepPage("max-day-pounds")
        toKilograms(phone)
        phone.goTo("Today")
        phone.keepPage("max-day-kilograms")
        readsKilograms(phone, "Today")

        phone.tap("Start max day", below: true)
        phone.waitForWorkout()
        phone.keep("workout")
        timed("max day", phone) { attempts(phone) }
        phone.finishWorkout()
        phone.keepPage("maxes", back: false)
        readsKilograms(phone, "the maxes")
        phone.leaveSummary(keeping: true)
        Launch.settle(1.5)

        phone.day(9, at: 12, launching: false) {}
        readsKilograms(phone, "Today the day after")
        phone.goTo("History")
        phone.keepPage("history")
        readsKilograms(phone, "History")
        if let squat = phone.find({ $0.label.hasPrefix("Back Squat") }) {
            phone.press(squat)
            Launch.settle(1)
            phone.keepPage("squat")
            readsKilograms(phone, "Back Squat")
        } else {
            phone.problem("History has no Back Squat", keeping: "no-squat")
        }
    }

    /// You › My gym › Units.
    @MainActor private func toKilograms(_ phone: MonthPhone) {
        phone.goTo("You")
        guard let gym = phone.find({ $0.label.hasPrefix("My gym") }) else {
            return phone.problem("You has no My gym row", keeping: "no-gym")
        }
        phone.press(gym)
        for _ in 0..<2 { phone.scrollDown() }
        Launch.settle(1)
        phone.tap("Units", below: true)
        phone.keep("units")
        phone.tap("Kilograms")
        Launch.settle(1)
        phone.keepPage("gym-kilograms")
        tapBar(.leading, phone)
    }

    /// No weight on screen is still in pounds.
    @MainActor private func readsKilograms(_ phone: MonthPhone, _ place: String) {
        let pounds = phone.look().nodes.first { $0.label.firstMatch(of: /\d\s?lb\b/) != nil }
        guard let pounds else { return }
        phone.problem("\(place) still reads pounds after the change: “\(pounds.label)”", keeping: "still-pounds")
    }

    /// Warms up, then three attempts at each lift. The fifth attempt of the day is missed.
    @MainActor private func attempts(_ phone: MonthPhone) {
        var tried = 0
        var idle = 0
        for _ in 0..<90 {
            let screen = phone.look()
            if let go = screen.button("Go for") {
                if tried < 3 { phone.keep("reps-left") }
                phone.tap(at: go.point)
            } else if let made = screen.button("Got it") {
                tried += 1
                phone.keep("attempt-\(tried)")
                let miss = tried == 5 ? screen.button("Missed it") : nil
                phone.tap(at: (miss ?? made).point)
                if miss != nil {
                    Launch.settle(1)
                    phone.keep("missed")
                }
            } else if let skip = screen.button("Skip rest") {
                phone.tap(at: skip.point)
            } else if let log = screen.keypadLog ?? screen.check {
                phone.tap(at: log.point)
            } else {
                idle += 1
                if idle == 3 { break }
            }
            Launch.settle(1.2)
            phone.wait(minutes: 1)
        }
        phone.keep("attempts-end")
        phone.log("\(tried) attempts")
        if tried < 9 { phone.problem("only \(tried) of 9 attempts came up", keeping: "attempts-short") }
    }
}
