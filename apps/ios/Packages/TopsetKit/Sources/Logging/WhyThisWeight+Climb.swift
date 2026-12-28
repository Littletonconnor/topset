import DesignSystem
import Foundation
import Store
import Training

/// Why this weight for a lift done before: last time, today and what comes next.
extension WhyThisWeight {
    /// Nil without a weight last time and one today to set side by side.
    static func climbStory(_ facts: Facts) -> Story? {
        guard facts.climbs, let last = facts.lastLb, let today = facts.todayLb, today > 0 else { return nil }
        var stacks = [
            stack(String(localized: "Last time"), last, facts), stack(String(localized: "Today"), today, facts),
        ]
        let next = nextLoad(facts, today: today)
        if let next { stacks.append(stack(String(localized: "Next"), next, facts)) }
        let (title, line) = step(facts, from: last, to: today)
        let learning = facts.learning.flatMap { learning($0, facts) }
        return Story(
            picture: .climb(stacks, ahead: next == nil ? [] : [3]), title: title, line: line,
            rows: Self.today(facts) + goesUp(facts), notes: (learning.map { [$0] } ?? []) + blocks(facts))
    }

    private static func stack(_ name: String, _ load: Double, _ facts: Facts) -> PercentWeeks.Week {
        .init(name: name, weight: plus(facts) + loadText(load), load: load)
    }

    /// Whether the lift's own reps move its weight next, so what comes next is known today.
    private static func isEarning(_ facts: Facts) -> Bool {
        (facts.learning ?? .calibrated) == .calibrated && facts.movesByReps && !facts.back && !facts.oneSetAtATime
            && !isLighter(facts) && !facts.setBySet && facts.reps != nil
    }

    private static func isLighter(_ facts: Facts) -> Bool { facts.deload || facts.decision == .deload }

    /// The weight after today's, or the full weight a lighter day goes back to.
    private static func nextLoad(_ facts: Facts, today: Double) -> Double? {
        if isLighter(facts) { return facts.earnedLb.flatMap { $0 > today ? $0 : nil } }
        return isEarning(facts) ? facts.nextLb : nil
    }

    /// "Goes up at" and "8, 8, 8": the reps that add weight.
    private static func goesUp(_ facts: Facts) -> [Story.Row] {
        guard isEarning(facts), facts.nextLb != nil, let goal = goal(facts), facts.plannedSets > 0 else { return [] }
        let reps =
            if facts.topSetOnly {
                String(localized: "\(goal) on your top set")
            } else if facts.plannedSets > 5 {
                String(localized: "\(goal) on every set")
            } else {
                Array(repeating: "\(goal)", count: facts.plannedSets).joined(separator: ", ")
            }
        // The reps were there last time and the effort was over, so the effort is what's left to earn.
        let atEffort =
            facts.decision == .hold && facts.lastReps.allSatisfy { $0 >= goal }
            ? facts.rpe.map { ", \(facts.effort.atMost($0.max))" } ?? "" : ""
        return [.init(label: String(localized: "Goes up at"), value: reps + atEffort)]
    }

    /// The reps every set needs: the top of the range, or its bottom for a newer lifter's barbell lifts.
    private static func goal(_ facts: Facts) -> Int? {
        facts.reps.map { Int(facts.linear ? $0.min : $0.max) }
    }

    /// Today against last time in a few words, and why.
    private static func step(_ facts: Facts, from last: Double, to today: Double) -> (title: String, line: String?) {
        let reason = facts.reason.map(facts.effort.reworded)
        if let told = special(facts, reason) { return told }
        let change = today - last
        if let planned = facts.plannedLb, loadText(planned) != loadText(today) {
            let line = String(
                localized: "The plan was \(loadLabel(planned)). The weight has moved since you started.")
            return (stepTitle(change), line)
        }
        guard loadText(abs(change)) != "0" else {
            let more = moreReps(facts)
            return (
                more == nil ? String(localized: "Same weight") : String(localized: "Same weight, more reps"),
                more ?? reason
            )
        }
        if change > 0 { return (stepTitle(change), earned(facts) ?? reason) }
        let back = String(localized: "A lighter weight puts every rep back in reach, then the weight climbs again.")
        return (
            stepTitle(change),
            facts.decision == .drop ? [reason, back].compactMap(\.self).joined(separator: " ") : reason
        )
    }

    private static func stepTitle(_ change: Double) -> String {
        guard loadText(abs(change)) != "0" else { return String(localized: "Same weight") }
        return change > 0
            ? String(localized: "Up \(loadLabel(change))") : String(localized: "Down \(loadLabel(-change))")
    }

    /// A lighter day, a first day back and a lift that moves set by set say so before the numbers do.
    private static func special(_ facts: Facts, _ reason: String?) -> (title: String, line: String?)? {
        if isLighter(facts) {
            let line = String(
                localized:
                    "A lighter workout lets fatigue clear. Next time picks up at the weight your last full workout earned."
            )
            return (String(localized: "Lighter today"), line)
        }
        if facts.back {
            let line = String(localized: "The load climbs back fast once you're lifting again.")
            return (String(localized: "Back after a break"), [reason, line].compactMap(\.self).joined(separator: " "))
        }
        guard facts.oneSetAtATime else { return nil }
        let line = String(localized: "The next weight is a big jump, so the other sets follow as you get stronger.")
        return (String(localized: "One set at a time"), [reason, line].compactMap(\.self).joined(separator: " "))
    }

    /// "You got 8, 8, 8 last time, the top of your range. Reps start again from 6." Nil when the reps don't say so.
    private static func earned(_ facts: Facts) -> String? {
        guard facts.decision == .addLoad, let reps = facts.reps, let goal = goal(facts), let got = got(facts),
            facts.lastReps.allSatisfy({ $0 >= goal })
        else { return nil }
        if facts.linear || reps.min == reps.max {
            return String(localized: "You got \(got) last time, every rep you planned.")
        }
        return String(
            localized: "You got \(got) last time, the top of your range. Reps start again from \(Int(reps.min)).")
    }

    /// "You got 10, 9, 8 last time. Add a rep to any set today." Nil when it was not the reps that held the weight.
    private static func moreReps(_ facts: Facts) -> String? {
        guard facts.movesByReps, facts.decision == .hold || facts.decision == .addReps, let reps = facts.reps,
            let goal = goal(facts), let got = got(facts), facts.lastReps.contains(where: { $0 < goal })
        else { return nil }
        if !facts.topSetOnly, facts.lastReps.count < facts.plannedSets {
            let done = facts.lastReps.count
            return String(localized: "You did \(done) of \(facts.plannedSets) sets last time. Do them all today.")
        }
        guard facts.lastReps.allSatisfy({ $0 >= Int(reps.min) }) else {
            return String(localized: "You got \(got) last time. Get every set to \(Int(reps.min)) first.")
        }
        return String(localized: "You got \(got) last time. Add a rep to any set today.")
    }

    /// Last time's reps, "10, 9, 8"; nil when there are too many to read at a glance.
    private static func got(_ facts: Facts) -> String? {
        (1...5).contains(facts.lastReps.count) ? facts.lastReps.map(String.init).joined(separator: ", ") : nil
    }
}
