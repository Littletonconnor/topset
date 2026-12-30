import XCTest

/// The places a phone said it froze, tapped through while the Mac notes what the app is busy with. A phone says how
/// long a screen froze and never why; the notes, in the run's log as `sample-<place>`, say why.
extension LifterChecksTests {
    /// You › Settings › Guide › Practice the basics, every page to the end.
    @MainActor func practice(_ phone: MonthPhone) {
        phone.goTo("You")
        phone.tap("Guide", below: true)
        let start = phone.app.buttons.matching(identifier: "guide-practice").firstMatch
        guard start.waitForExistence(timeout: 10) else {
            return phone.problem("the Guide has no practice", keeping: "no-practice")
        }
        note("practice", phone)
        start.tap()
        guard next(phone, within: 20) != nil else {
            return phone.problem("the practice never opened", keeping: "no-practice-page")
        }
        Launch.settle(2)
        if let check = phone.look().check { phone.tap(at: check.point) }
        for _ in 0..<8 {
            guard let point = next(phone, within: 3) else { break }
            phone.tap(at: point)
            Launch.settle(2)
        }
        phone.keep("practice-end")
        phone.tap("Done", within: 4)
    }

    /// Where the guide's Next is, once a tap would reach it. A page with a sheet has a second one under the sheet.
    @MainActor private func next(_ phone: MonthPhone, within seconds: Double) -> CGPoint? {
        let buttons = phone.app.buttons.matching(identifier: "guide-next")
        let end = Date().addingTimeInterval(seconds)
        repeat {
            if let top = buttons.allElementsBoundByIndex.first(where: \.isHittable) {
                return CGPoint(x: top.frame.midX, y: top.frame.midY)
            }
            Launch.settle(0.4)
        } while Date() < end
        return nil
    }

    /// Train › All cardio, scrolled and closed.
    @MainActor func cardio(_ phone: MonthPhone) {
        phone.goTo("Train")
        Launch.settle(2)
        note("cardio", phone)
        guard phone.tap("All cardio", below: true) else { return }
        Launch.settle(2)
        phone.keep("cardio-sheet")
        phone.app.swipeUp()
        phone.app.swipeDown()
        phone.tap("Close")
        Launch.settle(1)
    }

    /// Today, opened from another tab and scrolled to its end and back.
    @MainActor func today(_ phone: MonthPhone) {
        phone.goTo("You")
        note("today", phone)
        phone.goTo("Today")
        Launch.settle(2)
        for _ in 0..<4 { phone.scrollDown() }
        phone.keep("today-end")
        phone.scrollUp()
    }

    /// Back in a running workout after more than a minute away, which is when the app brings its clocks and skies up to
    /// date.
    @MainActor func backAfterAMinute(_ phone: MonthPhone) {
        guard inWorkout(phone) else { return }
        phone.leave()
        Launch.settle(68)
        note("back-in-workout", phone)
        phone.reopen()
        Launch.settle(3)
        phone.keep("back-after-a-minute")
        if phone.look().button("Minimize") == nil {
            phone.problem("the workout wasn’t on screen after a minute away", keeping: "not-in-workout")
        }
    }

    /// Past challenges, opened and scrolled, on a phone seeded with friends: the test lifters have never had a challenge.
    @MainActor func pastChallenges(_ phone: MonthPhone) {
        phone.leave()
        phone.app.terminate()
        phone.launch(fresh: true, seed: "friends")
        // A finished challenge opens on its result.
        phone.tap("Close", within: 8, optional: true)
        Launch.settle(1)
        // Friends on Today has the challenges; the page in You has only the list of friends.
        phone.goTo("Today")
        guard phone.tap("Friends", below: true) else { return }
        note("past-challenges", phone)
        guard phone.tap("Past challenges", below: true) else { return }
        // It froze a few seconds after it opened.
        Launch.settle(5)
        phone.keep("past-challenges")
        for _ in 0..<3 { phone.scrollDown() }
        phone.scrollUp()
    }

    /// Asks the Mac to note what the app does for the next half minute (`note_work` in scripts/xcode.sh), and waits
    /// for it to begin: it finishes the notes before these first, and takes the file away as it starts.
    @MainActor private func note(_ name: String, _ phone: MonthPhone) {
        let file = phone.folder.appending(path: "sampling")
        try? Data(name.utf8).write(to: file)
        for _ in 0..<80 where FileManager.default.fileExists(atPath: file.path) { Launch.settle(0.5) }
        Launch.settle(1)
    }
}
