import XCTest

/// Someone who has never lifted: no account, no AI, and a program from two questions.
/// They look up how a lift is done, stop one workout early and take a day off.
extension NightLiftersTests {
    @MainActor func firstTimer(_ phone: MonthPhone) {
        phone.keep("welcome")
        guard phone.tap("Start without an account"), phone.waitFor("Find my program") else { return }
        phone.keepPage("today-empty")
        timed("Find my program", phone) {
            phone.tap("Find my program")
            phone.keep("what-to-train")
            phone.tap("Muscle all over")
            phone.keep("how-long")
            phone.tap("Under a year")
            phone.keep("how-often")
            phone.tap("3 days")
            phone.keepPage("program")
        }
        phone.tap("Start ")
        Launch.settle(2)
        phone.goTo("Today")
        phone.keepPage("today-first")

        guard startToday(phone) else { return }
        howToDoIt(phone)
        timed("the first workout", phone) { phone.train() }
        phone.keep("workout-end")
        phone.finish()
        phone.keepPage("today-after")

        phone.day(2, at: 19, launching: false) {}
        phone.day(3, at: 18, launching: false) {
            guard startToday(phone) else { return }
            phone.train(.init(leaveSets: 4))
            phone.finish(.init(leaveSets: 4))
        }
        for tab in ["Train", "History", "You"] where phone.goTo(tab) {
            Launch.settle(1)
            phone.keepPage(tab.lowercased())
        }
    }

    /// The first lift's How to do it, read to the end.
    @MainActor private func howToDoIt(_ phone: MonthPhone) {
        phone.tap("More for")
        phone.tap("How to do it")
        Launch.settle(1)
        phone.keepPage("how-to-do-it", back: false)
        phone.tap("Close")
        Launch.settle(1)
    }
}
