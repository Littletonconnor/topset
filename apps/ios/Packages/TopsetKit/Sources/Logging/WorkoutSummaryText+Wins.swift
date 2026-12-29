import DesignSystem
import Foundation
import Store
import Training

/// The light summary: one big thing, the week, and every lift. Read from the same results as each lift's
/// row, so a lift's sheet always agrees with the row that opened it.
extension WorkoutSummaryText {
    /// The workout's one big thing: new bests, a lifetime count, the first one back, or else the sets done.
    struct Hero: Equatable {
        /// The bar a best was lifted on, or the lifter doing it for a lift with none.
        struct Bar: Equatable {
            var exerciseID: String
            var loadLb: Double?
        }

        var title: String
        var detail: String?
        /// Nil shows the day's lifts.
        var bar: Bar?
    }

    /// Everything the light summary shows, worked out once when the screen
    /// opens so the view only lays it out.
    struct Summary: Equatable {
        /// "Upper A · 58 min".
        var eyebrow: String
        var hero: Hero
        /// The day's lifts, for the picture.
        var lifts: [WorkoutFloor.Lift]
        /// What the first workout after weeks away kept.
        var back: Back?
        var next: NextTimes
        /// The lifts with a new best today.
        var bests: Set<String>
        /// How each lift short of its plan fell short: "3 of 4 sets done."
        var short: [String: String]
        /// The week this workout filled; nil before it is read.
        var week: Week?

        init(_ result: WorkoutResult, week: FinishWeek? = nil, effort: EffortScale = .rpe) {
            eyebrow = "\(result.name) · \(WorkoutShare.minutes(result.figures.durationSeconds))"
            back = WorkoutSummaryText.back(result)
            hero =
                WorkoutSummaryText.bestHero(result) ?? week.flatMap { WorkoutSummaryText.milestone($0.lifetime) }
                ?? back.map { Hero(title: String(localized: "First one back"), detail: $0.eyebrow) }
                ?? WorkoutSummaryText.plainHero(result)
            self.week = week.map(WorkoutSummaryText.week)
            next = NextTimes(result)
            let bests = Set(result.bests.map(\.exerciseID))
            self.bests = bests
            lifts = next.lifts.map { lift in
                WorkoutFloor.Lift(
                    lift.exerciseID, sets: lift.sets.count(where: \.type.isWork),
                    isBest: bests.contains(lift.exerciseID))
            }
            // A lighter session is short on purpose.
            short =
                result.deload
                ? [:]
                : Dictionary(
                    next.lifts.filter(WorkoutSummaryText.fellShort).map {
                        ($0.exerciseID, WorkoutSummaryText.why($0, effort: effort))
                    }, uniquingKeysWith: { first, _ in first })
        }
    }

    /// "2 new bests" with a line per best; nil on a day with none.
    static func bestHero(_ result: WorkoutResult) -> Hero? {
        guard let first = result.bests.first else { return nil }
        let count = result.bests.count
        return Hero(
            title: count == 1 ? "New best" : "\(count) new bests",
            detail: result.bests.prefix(2).map { bestLine($0, in: result) }.joined(separator: "\n"),
            bar: .init(exerciseID: first.exerciseID, loadLb: first.best.set.loadLb))
    }

    /// The sets done, over the biggest gain on last time or that the plan was kept.
    static func plainHero(_ result: WorkoutResult) -> Hero {
        let sets = result.figures.workingSets
        return Hero(
            title: sets == 1 ? "1 set" : "\(sets) sets",
            detail: result.lead.map(gainText) ?? (didAll(result) ? "Every planned set done" : nil))
    }

    /// "Barbell Bench Press 230 × 6, est. max up 7 lb" or "…, est. max 247 lb" on a first best.
    private static func bestLine(_ best: WorkoutResult.Best, in result: WorkoutResult) -> String {
        let max = best.best.e1rmLb
        let added = result.nextTimes.first { $0.exerciseID == best.exerciseID }?.addedLoad ?? false
        let set = ExerciseReadout.line([best.best.set], added: added).map { "\(best.name) \($0)" } ?? best.name
        if let previous = best.previousLb, loadText(max - previous, whole: true) != "0" {
            return "\(set), est. max up \(loadLabel(max - previous, whole: true))"
        }
        return "\(set), est. max \(loadLabel(max, whole: true))"
    }

    /// "1 more rep than last time on Back Squat", "10 lb more than last time on Back Squat".
    private static func gainText(_ lead: VersusLastTime) -> String {
        switch lead.gain {
        case .heavier(let byLb): "\(loadLabel(byLb)) more than last time on \(lead.name)"
        case .moreReps(let reps): "\(reps == 1 ? "1 more rep" : "\(reps) more reps") than last time on \(lead.name)"
        }
    }

    /// Short of its plan and staying where it is: one coming down says so beside its weight.
    static func fellShort(_ next: WorkoutResult.NextTime) -> Bool {
        (next.decision == .hold || next.decision == .addReps) && short(next)
    }

    /// Every lift done with next time's weight, in the order they were done.
    struct NextTimes: Equatable {
        var lifts: [WorkoutResult.NextTime] = []
        /// The first whose weight moves, else the first: the one the guide points at.
        var leading: WorkoutResult.NextTime?
        /// "5 lifts go back up after the deload"; nil after any other workout.
        var note: String?

        init(_ result: WorkoutResult) {
            lifts = result.nextTimes.filter(WorkoutSummaryText.trained)
            leading = lifts.first(where: WorkoutSummaryText.goesUp) ?? lifts.first(where: comesDown) ?? lifts.first
            let up = lifts.count(where: WorkoutSummaryText.goesUp)
            guard result.deload, up > 0 else { return }
            note = up == 1 ? "1 lift goes back up after the deload" : "\(up) lifts go back up after the deload"
        }

        private func comesDown(_ next: WorkoutResult.NextTime) -> Bool {
            if case .down = WorkoutSummaryText.change(next) { return true }
            return next.decision == .drop || next.decision == .deload
        }
    }

    static func goesUp(_ next: WorkoutResult.NextTime) -> Bool {
        if next.decision == .addLoad { return true }
        if case .up = change(next) { return next.decision == .hold || next.decision == .addReps }
        return false
    }

    /// Whether the lift had a working set, rather than only a warm-up.
    static func trained(_ next: WorkoutResult.NextTime) -> Bool {
        next.sets.contains { $0.type.isWork }
    }

    /// Fewer sets than planned, or a set under the low end of its reps.
    static func short(_ next: WorkoutResult.NextTime) -> Bool {
        guard next.measure == nil, let range = next.reps else { return false }
        let sets = next.sets.filter { ($0.type == .working || $0.type == .failure) && $0.reps != nil }
        guard !sets.isEmpty else { return false }
        if let planned = next.plannedSets, sets.count < planned { return true }
        return sets.contains { Double($0.reps ?? 0) < range.min }
    }

    /// Whether every lift with a plan got all of its sets, and none was left out.
    private static func didAll(_ result: WorkoutResult) -> Bool {
        let planned = result.nextTimes.filter { $0.plannedSets != nil }
        return result.skippedLifts == 0 && !planned.isEmpty
            && planned.allSatisfy { next in next.sets.filter { $0.type.isWork }.count >= (next.plannedSets ?? 0) }
    }
}
