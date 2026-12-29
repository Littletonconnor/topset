import XCTest

/// What gets in the way of training: runs, missed days, a sore shoulder, no
/// time and an app that iOS ends.
extension LiveMonthTests {
    /// Adds a run nothing recorded. `time` is typed as digits: 13000 is 1:30:00.
    /// `pace` is the mile time they make, which shows whether every digit was taken.
    @MainActor func addRun(_ phone: MonthPhone, miles: String, time: String, pace: String = "10:00") {
        phone.goTo("Train")
        phone.tap("All cardio", below: true)
        Launch.settle(1)
        phone.tap("Add past cardio", below: true)
        guard phone.waitFor("per mile", within: 8) else { return }
        Launch.settle(1)
        phone.enter(miles)
        if let field = phone.look().field(besides: "Time") {
            phone.tap(at: field.point)
            Launch.settle(0.6)
        }
        phone.enter(time)
        Launch.settle(0.6)
        phone.keep("run-typed")
        if !phone.look().nodes.contains(where: { $0.label.hasPrefix(pace) }) {
            phone.problem("\(miles) mi typed with \(time) doesn’t read \(pace) a mile", keeping: "run-mistyped")
        }
        phone.tap("Save", within: 3)
        phone.saved += 1
        Launch.settle(2)
        phone.keepPage("run-saved", screens: 2)
        phone.tap("Done", within: 2, optional: true)
        phone.answerSystem()
        phone.goTo("Today")
    }

    /// Moves a missed workout the way Today suggests, from its sheet.
    @MainActor func fixMissed(_ phone: MonthPhone) {
        choose(phone, among: ["Move ", "Add ", "Skip "], named: "missed")
    }

    /// Gives the legs a day after a long run, from its sheet.
    @MainActor func restLegs(_ phone: MonthPhone) {
        choose(phone, among: ["Swap ", "Move ", "Fewer "], named: "legs")
    }

    /// Opens the first waiting row that asks one of `titles`, then taps its sheet's button.
    @MainActor private func choose(_ phone: MonthPhone, among titles: [String], named name: String) {
        let row = phone.find { node in node.label.contains("?") && titles.contains { node.label.hasPrefix($0) } }
        defer { phone.scrollUp() }
        guard let row else {
            return phone.problem("Today asks nothing about \(name)", keeping: "missing-\(name)")
        }
        phone.log("asks \(row.label)")
        // Left of the pill, where a tap opens every choice.
        phone.press(row, at: CGPoint(x: row.frame.minX + 90, y: row.frame.midY))
        phone.keep("\(name)-choices")
        let answers = [
            "Swap", "Move", "Add", "Skip", "Move every week", "Swap every week", "Do fewer sets",
        ]
        if let button = phone.look().nodes.last(where: { $0.kind == .button && answers.contains($0.label) }) {
            phone.press(button)
        } else {
            phone.problem("the sheet about \(name) has no answer to tap", keeping: "\(name)-no-answer")
        }
        phone.keep("\(name)-done")
        // The toast with Undo leaves before the next tap.
        Launch.settle(5)
    }

    /// This hurts, on the lift that is open.
    @MainActor func hurts(_ phone: MonthPhone) {
        phone.tap("More for", within: 3)
        phone.keep("lift-menu")
        phone.tap("This hurts", within: 3)
        Launch.settle(1)
        phone.keep("hurts-where")
        for spot in ["Shoulder", "Elbow", "Knee", "Lower back"] where phone.look().button(spot) != nil {
            phone.tap(spot, within: 1)
            break
        }
        Launch.settle(1)
        phone.keep("hurts-answer")
        if !phone.tap("Swap it in", within: 2, optional: true) { phone.tap("Stop this lift today", within: 2) }
        Launch.settle(1)
        phone.keep("hurts-after")
    }

    /// iOS ends the app halfway through a workout, and the lifter opens it again.
    @MainActor func endedByIOS(_ phone: MonthPhone) {
        phone.keep("before-ended")
        phone.leave()
        phone.app.terminate()
        phone.wait(minutes: 4)
        phone.launch()
        phone.keep("after-ended")
    }

    /// Twenty-five minutes for today's workout.
    @MainActor func shortOnTime(_ phone: MonthPhone) {
        phone.tap("More", within: 3)
        phone.tap("Short on time", within: 3)
        Launch.settle(0.8)
        phone.keep("short-choices")
        let times = phone.look().nodes.filter { $0.kind == .button && $0.label.hasSuffix(" min") }
        if let time = times.first { phone.tap(at: time.point) }
        Launch.settle(1)
        phone.keepPage("today-short", screens: 2)
    }
}
