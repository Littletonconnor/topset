import XCTest

/// Riley's workout: a weight typed with a digit too many, and a phone with no space left.
extension LifterChecksTests {
    /// A set, from "Set 2, 195 × 5, RPE 8, logged".
    private struct Line {
        let node: MonthScreen.Node
        let set: String
        /// As shown, whole pounds.
        let weight: String
    }

    @MainActor private func lines(_ phone: MonthPhone) -> [Line] {
        phone.look().nodes.compactMap { node -> Line? in
            guard node.kind == .button, let match = node.label.firstMatch(of: #/^(Set \d+), ([\d,]+)[\d.]* × /#) else {
                return nil
            }
            return Line(node: node, set: String(match.1), weight: String(match.2.filter { $0 != "," }))
        }
    }

    /// The set to log next, on its card: "Set 3 of 3" over its weight.
    @MainActor private func open(_ phone: MonthPhone) -> Line? {
        let nodes = phone.look().nodes
        guard let set = nodes.lazy.compactMap({ $0.label.wholeMatch(of: /(Set \d+) of \d+/)?.1 }).first,
            let field = nodes.first(where: { $0.kind == .button && $0.label.hasPrefix("lb ") })
        else { return nil }
        return Line(node: field, set: String(set), weight: String(field.label.prefix { $0 != "." }.filter(\.isNumber)))
    }

    /// Types `weight` into a set's weight, and logs or saves it.
    @MainActor private func type(_ weight: String, into line: Line, _ phone: MonthPhone) {
        phone.tap(at: line.node.point)
        Launch.settle(0.9)
        phone.type(weight)
        phone.keep("weight-typed")
        logTyped(phone)
    }

    @MainActor private func logTyped(_ phone: MonthPhone) {
        if let log = phone.look().keypadLog { phone.tap(at: log.point) } else { phone.tap("Save set", within: 3) }
        Launch.settle(1)
    }

    /// `weight` with a digit too many: a 0 behind it where the keypad takes that much, else a 1 in front.
    private func slipped(_ weight: String) -> String {
        let longer = weight + "0"
        return (Int(longer) ?? .max) <= 2000 ? longer : "1" + weight
    }

    /// The page brings the question into sight above the rest, however far down its set is.
    @MainActor private func asksAboutWeight(_ phone: MonthPhone) -> Bool {
        for _ in 0..<8 {
            let screen = phone.look()
            let rest = screen.button("Skip rest")?.frame.minY ?? .infinity
            if let answer = screen.button("It's right"), answer.frame.maxY < rest { return true }
            Launch.settle(0.5)
        }
        phone.problem("the question about the weight isn’t in sight", keeping: "question-out-of-sight")
        return false
    }

    /// The first set logged far too heavy, asked about, and fixed.
    @MainActor func tooHeavy(_ phone: MonthPhone) {
        guard phone.signOut(), phone.signIn(as: "riley@example.com") else { return }
        phone.waitForAll(of: "riley")
        phone.goTo("Today")
        phone.keepPage("riley-today")
        guard phone.tap("Start ") else { return }
        phone.waitForWorkout()
        guard let first = lines(phone).first else {
            return phone.problem("the workout shows no set with a weight", keeping: "no-set")
        }
        phone.log("\(first.set) is planned at \(first.weight)")
        type(slipped(first.weight), into: first, phone)
        phone.answerSystem()
        guard asksAboutWeight(phone) else { return }
        phone.keep("asks-about-weight")
        if phone.onPhone()?.doubted != 1 { phone.problem("the weight isn’t marked in doubt", keeping: "not-doubted") }
        phone.tap("Fix")
        phone.type(first.weight)
        logTyped(phone)
        phone.keep("weight-fixed")
        if phone.look().says("It's right") {
            phone.problem("a fixed weight is still asked about", keeping: "asks-still")
        }
        if phone.onPhone()?.doubted != 0 { phone.problem("the fixed weight is still in doubt", keeping: "in-doubt") }
    }

    /// Two sets logged with no space, then space again. Every one is there after iOS ends the app.
    @MainActor func phoneFull(_ phone: MonthPhone) {
        guard inWorkout(phone) else { return }
        guard let before = phone.onPhone()?.running else { return }
        phone.fill(true)
        defer { phone.fill(false) }
        logNext(phone)
        let says = phone.waitFor("Your last sets aren", within: 8)
        phone.keep("not-saved")
        logNext(phone)
        if let now = phone.onPhone()?.running, now != before {
            phone.problem(
                "\(now - before) sets were saved on a full phone, so this proves nothing", keeping: "not-full")
        }
        phone.fill(false)
        if says { phone.tap("Try again") }
        Launch.settle(1.5)
        if phone.look().says("Your last sets aren") {
            phone.problem("it still says the sets aren’t saved", keeping: "still-unsaved")
        }
        let after = phone.onPhone()?.running ?? 0
        if after != before + 2 { phone.problem("\(after - before) of 2 sets were kept", keeping: "sets-lost") }
        reopenFromNothing(phone)
        if phone.look().button("Minimize") == nil, !phone.backToWorkout() {
            phone.problem("the workout is gone", keeping: "workout-gone")
        }
        phone.keep("back-in-workout")
        if phone.onPhone()?.running != after { phone.problem("sets went as the app closed", keeping: "sets-gone") }
    }

    /// Back in the running workout, or in a new one when a check that failed left none.
    @MainActor func inWorkout(_ phone: MonthPhone) -> Bool {
        if phone.look().button("Minimize") != nil || phone.backToWorkout() { return true }
        if phone.tap("Start ", within: 3, optional: true) {
            phone.waitForWorkout()
            return true
        }
        phone.problem("no workout is running", keeping: "no-workout")
        return false
    }

    @MainActor private func logNext(_ phone: MonthPhone) {
        guard let check = phone.look().check else { return phone.problem("no set to log", keeping: "no-check") }
        phone.tap(at: check.point)
        Launch.settle(1.2)
        if phone.look().button("Hide keypad") != nil { logTyped(phone) }
        phone.answerSystem()
    }

    /// The last set is far too heavy, and Riley finishes without fixing it. Only the summary's Fix lets it count.
    @MainActor func tooHeavyAtTheEnd(_ phone: MonthPhone) {
        guard inWorkout(phone) else { return }
        let before = phone.onPhone()?.lifts ?? []
        phone.train(.init(leaveSets: 1))
        guard let last = open(phone) else {
            return phone.problem("no last set to type into", keeping: "no-last-set")
        }
        type(slipped(last.weight), into: last, phone)
        _ = asksAboutWeight(phone)
        phone.finishWorkout()
        guard phone.find({ $0.label == "Fix" }) != nil else {
            return phone.problem("the summary doesn’t ask about the weight", keeping: "summary-silent")
        }
        phone.keep("summary-asks")
        holdAgainst(before, phone)
        phone.tap("Fix")
        Launch.settle(1)
        let heavy = slipped(last.weight)
        guard
            let box = phone.find({ node in
                node.label.replacing(",", with: "").firstMatch(of: /\d+/)?.0 == heavy[...]
                    && !node.label.hasPrefix("Set")
            })
        else { return phone.problem("Edit sets doesn’t show \(heavy)", keeping: "no-heavy-box") }
        phone.tap(at: box.point)
        Launch.settle(0.8)
        phone.type(last.weight)
        phone.tap("Save set", within: 3)
        phone.keep("edited")
        phone.tap("Save", within: 3)
        Launch.settle(2)
        phone.keepPage("summary-fixed", back: false)
        if phone.onPhone()?.doubted != 0 { phone.problem("the weight is in doubt after Fix", keeping: "doubt-after") }
        holdAgainst(before, phone)
        phone.leaveSummary(keeping: true)
    }

    /// No best and no next weight may have jumped: a digit too many is ten times over.
    @MainActor private func holdAgainst(_ before: [MonthPhone.Holds.Lift], _ phone: MonthPhone) {
        for lift in phone.onPhone()?.lifts ?? [] {
            guard let was = before.first(where: { $0.id == lift.id }) else { continue }
            phone.log(
                "\(lift.id): best \(was.best ?? 0) to \(lift.best ?? 0), next \(was.next ?? 0) to \(lift.next ?? 0)")
            if (lift.best ?? 0) > (was.best ?? .infinity) * 1.5 || (lift.next ?? 0) > (was.next ?? .infinity) * 1.5 {
                phone.problem("\(lift.id) jumped to a best of \(lift.best ?? 0)", keeping: "best-jumped")
            }
        }
    }
}
