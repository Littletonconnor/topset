import Store
import Training

/// A lift that climbs one set at a time, in the summary: "20 lb on set 1", why one set moves and which follows.
extension WorkoutSummaryText {
    /// "on set 1", "on sets 1 and 2", "on sets 1 to 3".
    static func onSets(_ count: Int) -> String {
        "on \(setsText(count))"
    }

    /// How far the set that moves next time goes from what it did today: the
    /// newest of the first sets, else the last set. Nil when the lift moves all its sets together.
    static func climbed(_ next: WorkoutResult.NextTime) -> Double? {
        let loads = judged(next).compactMap(\.loadLb)
        guard let load = next.loadLb, let last = loads.last, let top = loads.max() else { return nil }
        guard let first = next.climb.firstSets else {
            // The rest catch up with the first sets, which were at this load today.
            return next.decision == .addLoad && load == top && last < top ? load - last : nil
        }
        let newest = loads.indices.contains(first.sets - 1) ? loads[first.sets - 1] : last
        return first.loadLb == newest ? load - last : first.loadLb - newest
    }

    /// "One set is ready for 20 lb. All three aren't yet." the first time set
    /// 1 goes up; nil when the rule's own line says it better.
    static func climbingWhy(_ next: WorkoutResult.NextTime) -> String? {
        guard let first = next.climb.firstSets, first.sets == 1, next.decision == .addLoad, !assisted(next) else {
            return nil
        }
        let all =
            switch next.plannedSets ?? judged(next).count {
            case 2: "Both"
            case 3: "All three"
            case 4: "All four"
            default: "All of them"
            }
        return "One set is ready for \(loadLabel(first.loadLb)). \(all) aren't yet."
    }

    /// "Set 2 moves up once set 1 reaches 8 reps." Nil when the reason already says what comes next.
    static func climbingGoal(_ next: WorkoutResult.NextTime, effort scale: EffortScale) -> Goal? {
        guard !assisted(next), let range = next.reps, (next.loadLb ?? 0) > 0 else { return nil }
        guard let first = next.climb.firstSets else {
            let sets = judged(next)
            guard sets.contains(where: { Double($0.reps ?? 0) < range.max }) else { return nil }
            let effort = next.rpe.map { ", \(scale.atMost($0.max))" } ?? ""
            return Goal(label: "To add weight", text: "\(everySet(sets.count)) at \(Int(range.max)) reps\(effort).")
        }
        guard next.decision != .addReps else { return nil }
        let reach = first.sets == 1 ? "reaches" : "reach"
        let text = "Set \(first.sets + 1) moves up once \(setsText(first.sets)) \(reach) \(Int(first.reps.max)) reps."
        return Goal(label: "Then", text: text)
    }

    private static func setsText(_ count: Int) -> String {
        switch count {
        case 1: "set 1"
        case 2: "sets 1 and 2"
        default: "sets 1 to \(count)"
        }
    }
}
