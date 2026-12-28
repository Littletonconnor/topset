import XCTest

/// Practice and the cardio sheet, tapped through while the Mac notes what the
/// app is busy with. A phone says how long a screen froze and never why; the
/// notes, in the run's log as `sample-practice` and `sample-cardio`, say why.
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
        let next = phone.app.buttons["guide-next"]
        guard next.waitForExistence(timeout: 20) else {
            return phone.problem("the practice never opened", keeping: "no-practice-page")
        }
        Launch.settle(2)
        if let check = phone.look().check { phone.tap(at: check.point) }
        for _ in 0..<8 where next.waitForExistence(timeout: 3) {
            next.tap()
            Launch.settle(2)
        }
        phone.keep("practice-end")
        phone.tap("Done", within: 4)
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
    }

    /// Asks the Mac to note what the app does for the next half minute (`note_work` in scripts/xcode.sh).
    @MainActor private func note(_ name: String, _ phone: MonthPhone) {
        try? Data(name.utf8).write(to: phone.folder.appending(path: "sampling"))
        Launch.settle(3)
    }
}
