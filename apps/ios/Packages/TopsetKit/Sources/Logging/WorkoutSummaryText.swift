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

    /// "Est. max 247 lb, up 7 lb on your last best."
    static func best(_ best: WorkoutResult.Best) -> String {
        let max = "Est. max \(loadLabel(best.best.e1rmLb, whole: true))"
        guard let previous = best.previousLb else { return "\(max)." }
        let gain = best.best.e1rmLb - previous
        guard loadText(gain, whole: true) != "0" else { return "\(max)." }
        return "\(max), up \(loadLabel(gain, whole: true)) on your last best."
    }

    /// Next time's weight with its rep range, or the reps alone on a lift
    /// with no weight, a bodyweight lift included; a hold's time, a carry's
    /// weight and distance, a piece's distance. Nil when there is nothing to aim for.
    static func target(_ next: WorkoutResult.NextTime) -> Target? {
        if let measure = next.measure { return measuredTarget(next, measure) }
        let reps = next.reps.map(range)
        if let first = next.climb.firstSets {
            return Target(value: loadText(first.loadLb), unit: WeightUnit.current.symbol, detail: onSets(first.sets))
        }
        if let load = next.loadLb, !bodyweightOnly(next) {
            let shown = next.addedLoad ? "+\(loadText(load))" : loadText(load)
            return Target(value: shown, unit: WeightUnit.current.symbol, detail: reps.map { "\($0) reps" })
        }
        return reps.map { Target(value: $0, unit: "reps", detail: nil) }
    }

    /// A lift done at bodyweight with nothing added: it moves by reps, so
    /// it shows no weight and no weight-finding line.
    static func bodyweightOnly(_ next: WorkoutResult.NextTime) -> Bool {
        let assisted = next.columns?.columns.contains(.load(.assist)) ?? false
        return next.measure == nil && !next.addedLoad && !assisted && (next.loadLb ?? 0) == 0
    }

    /// "0:45", "75 lb · 40–60 yd", "500 m · beat 1:58".
    private static func measuredTarget(_ next: WorkoutResult.NextTime, _ measure: MeasureRange) -> Target? {
        let scale = next.columns?.distanceScale ?? .short
        let distance = measure.distanceM.map { metres in
            metres.min == metres.max
                ? scale.text(metres.min) : "\(decimalText(scale.value(ofMetres: metres.min)))–\(scale.text(metres.max))"
        }
        if let load = next.loadLb, load > 0 {
            let detail = distance ?? measure.seconds.map { timeText($0.min) }
            return Target(value: loadText(load), unit: WeightUnit.current.symbol, detail: detail)
        }
        if let distance {
            return Target(value: distance, unit: "", detail: measure.seconds.map { "beat \(timeText($0.min))" })
        }
        return measure.seconds.map { Target(value: timeText($0.min), unit: "", detail: nil) }
    }

    /// The lift's working sets today: "195 × 8 · 8 · 8", "0:45 · 0:40".
    static func sets(_ next: WorkoutResult.NextTime) -> String? {
        guard let columns = next.columns else { return ExerciseReadout.line(next.sets, added: next.addedLoad) }
        return ExerciseReadout.line(next.sets, columns: columns)
    }

    private static func range(_ bounds: Bounds) -> String {
        let low = Int(bounds.min)
        let high = Int(bounds.max)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }
}
