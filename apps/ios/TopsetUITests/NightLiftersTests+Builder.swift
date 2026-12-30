import XCTest

/// Someone who has their own way of training: six days a week built from nothing,
/// with a superset and a drop set, then trained, and every set in their account.
extension NightLiftersTests {
    @MainActor func builder(_ phone: MonthPhone) {
        guard phone.signIn(as: "builder@example.com"), phone.waitFor("Find my program") else { return }
        phone.goTo("Train")
        phone.keepPage("train-empty")
        phone.tap("New workout or program")
        phone.keep("new-program-menu")
        phone.tap("Build it yourself")
        Launch.settle(1)
        guard sixDays(phone) else { return }
        firstDay(phone)
        phone.tap("Fill these days for me")
        Launch.settle(4)
        phone.keepPage("week-filled")
        phone.tap("Next: review")
        Launch.settle(1)
        phone.keepPage("review", screens: 4, back: false)
        phone.tap("Save and start")
        Launch.settle(2)
        phone.goTo("Today")
        phone.keepPage("today")

        guard startToday(phone) else { return }
        timed("a workout with a superset and a drop set", phone) {
            phone.train(.init(after: (sets: 9, run: { phone.keep("superset") })))
        }
        phone.keep("workout-end")
        phone.finish()
        phone.compareWithServer()

        phone.day(16, at: 18, launching: false) {}
        phone.goTo("Train")
        phone.keepPage("train")
        phone.goTo("History")
        phone.keepPage("history")
    }

    /// Strength, Monday to Saturday.
    @MainActor private func sixDays(_ phone: MonthPhone) -> Bool {
        phone.tap("Strength")
        for day in ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"] {
            guard let button = phone.look().button(day), !button.isSelected else { continue }
            phone.press(button)
        }
        phone.keepPage("goal-and-days")
        guard phone.tap("Next: days") else { return false }
        Launch.settle(1)
        phone.keep("week-empty")
        return true
    }

    /// Monday: four lifts found by name, the arms as a superset and the rows ending in a drop.
    @MainActor private func firstDay(_ phone: MonthPhone) {
        phone.tap("Mon,")
        Launch.settle(1.5)
        phone.keep("add-exercises")
        for name in ["Barbell Bench Press", "Barbell Row", "Dumbbell Curl", "Triceps Rope Pushdown"] {
            search(name, phone)
        }
        phone.tap("Add 4 exercises")
        Launch.settle(1)

        phone.tap("More for Dumbbell Curl", below: true)
        phone.keep("lift-menu")
        phone.tap("Superset with")
        Launch.settle(1)
        phone.keep("superset-with")
        tapBar(.trailing, phone)

        phone.tap("More for Barbell Row")
        phone.tap("Edit sets, reps and weight")
        Launch.settle(1)
        phone.keep("sets-and-reps")
        phone.tap("Style", below: true)
        phone.keep("styles")
        phone.tap("Drop set")
        Launch.settle(0.8)
        phone.keep("drop-set")
        phone.tap("Save")
        Launch.settle(1)
        phone.keepPage("day")
        tapBar(.leading, phone)
        Launch.settle(1)
    }

    /// Finds a lift by its name and picks it. The comma ends the name: longer names start the same way.
    @MainActor private func search(_ name: String, _ phone: MonthPhone) {
        let field = phone.app.searchFields.firstMatch
        guard field.waitForExistence(timeout: 5) else {
            return phone.problem("Add exercise has no search", keeping: "no-search")
        }
        if !phone.tap("Clear text", within: 1, optional: true) { field.tap() }
        phone.enter(name)
        Launch.settle(1)
        phone.keep("search-\(TourCamera.slug(name))")
        phone.tap("\(name),")
    }
}
