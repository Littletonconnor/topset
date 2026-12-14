import Store
import Training

/// The words and numbers the Workout complete screen shows, worked out from
/// the finished workout. Pure, so the screen only lays out strings.
enum WorkoutSummaryText {
    /// The target's big number, its unit and the line under it.
    struct Target: Equatable {
        var value: String
        var unit: String
        var detail: String?
    }

    /// One line that closes the session: "2 new bests. 3 lifts go up next time."
    /// A lift that drops or deloads is counted as going lighter.
    static func verdict(bests: Int, nextTimes: [WorkoutResult.NextTime]) -> String {
        let ups = nextTimes.filter { $0.decision == .addLoad }.count
        let downs = nextTimes.filter { $0.decision == .drop || $0.decision == .deload }.count
        let next =
            switch (ups, downs) {
            case (0, 0): "Same weights next time."
            case (_, 0): "\(lifts(ups)) up next time."
            case (0, _): "\(lifts(downs)) lighter next time."
            default: "\(lifts(ups)) up, \(downs) lighter next time."
            }
        switch bests {
        case 0: return next
        case 1: return "1 new best. \(next)"
        default: return "\(bests) new bests. \(next)"
        }
    }

    /// "1 lift goes", "3 lifts go".
    private static func lifts(_ count: Int) -> String {
        count == 1 ? "1 lift goes" : "\(count) lifts go"
    }

    /// "Strongest yet. Est. 1RM 247 lb, up 7 lb."
    static func best(_ best: WorkoutResult.Best) -> String {
        let max = "Strongest yet. Est. 1RM \(loadLabel(best.best.e1rmLb, whole: true))"
        guard let previous = best.previousLb else { return "\(max)." }
        let gain = best.best.e1rmLb - previous
        guard loadText(gain, whole: true) != "0" else { return "\(max)." }
        return "\(max), up \(loadLabel(gain, whole: true))."
    }

    /// Next time's weight with its rep range, or the reps alone on a lift
    /// with no weight. Nil when there is nothing to aim for (timed holds).
    static func target(_ next: WorkoutResult.NextTime) -> Target? {
        let reps = next.reps.map(range)
        if let load = next.loadLb {
            let shown = next.addedLoad ? "+\(loadText(load))" : loadText(load)
            return Target(value: shown, unit: WeightUnit.current.symbol, detail: reps.map { "\($0) reps" })
        }
        return reps.map { Target(value: $0, unit: "reps", detail: nil) }
    }

    /// The lift's working sets today: "195 × 8 · 8 · 8".
    static func sets(_ next: WorkoutResult.NextTime) -> String? {
        ExerciseReadout.line(next.sets, added: next.addedLoad)
    }

    /// A quiet tag for a lift Topset is still learning.
    static func calibration(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: "Finding its weight"
        case .settling: "Settling in"
        case .calibrated: nil
        }
    }

    private static func range(_ bounds: Bounds) -> String {
        let low = Int(bounds.min)
        let high = Int(bounds.max)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }
}
