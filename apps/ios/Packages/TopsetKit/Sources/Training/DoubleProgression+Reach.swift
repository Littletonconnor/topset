// Loads out of reach, ported from the out-of-reach rule in
// packages/training/src/progression/double.ts: three misses in a row with no
// reps gained, where a stall can't bring the load down (an assisted lift, or
// a dumbbell whose next one down is a big step).

extension DoubleProgression {
    /// Misses in a row at one load, with no reps gained across them, before the load comes down whatever the rule.
    static let outOfReachMisses = 3
    /// A best set this many reps under the range is far out of reach: worth a big kit step down.
    static let farShort = 3

    /// Whether the newest of the last `streak` sessions at this load has more reps than the oldest: still climbing.
    static func gainingReps(_ judged: Judged, streak: Int) -> Bool {
        let input = judged.input
        let totals = input.history.filter { !$0.deload }.prefix(streak)
            .map { judgedSets($0, scheme: input.prescription.scheme) }
            .filter { !$0.isEmpty && liftedLoad($0, assisted: input.isAssisted) == judged.load }
            .map { sets in sets.reduce(0) { $0 + ($1.reps ?? 0) } }
        return (totals.first ?? 0) > (totals.last ?? 0)
    }

    /// Three misses in a row with no reps gained, where stalls can't help: an
    /// assisted lift takes 5% more help (10% when 2 or more reps short), and on
    /// coarse kit (15 to 10 lb dumbbells) the load steps down once the best set
    /// is 3 or more reps under the range, however big the step. With nothing
    /// lighter, an easier variation is suggested. Nil when the load holds: fine
    /// kit leaves it to stalls.
    static func outOfReach(_ judged: Judged, streak: Int) -> NextTargetResult? {
        let input = judged.input
        let load = judged.load
        let minimum = Int(input.prescription.reps?.min ?? 0)
        let reps = judged.sets.map { $0.reps ?? 0 }
        let pct = minimum - (reps.min() ?? 0) >= 2 ? 0.1 : 0.05
        let far = minimum - (reps.max() ?? 0) >= farShort
        let under =
            "Under \(decimalText(input.prescription.reps?.min ?? 0)) reps \(times(streak)) at \(loadText(load))."
        var down: Double?
        if input.isAssisted {
            let helped = Loads.snap(
                max(load * (1 + pct), load + 0.01), loadingType: input.loadingType, gym: input.gym, mode: .up)
            down = helped > load ? helped : nil
        } else if Loads.lighter(load, by: pct, loadingType: input.loadingType, gym: input.gym) != nil {
            // A fine step down: stalls take it, on the program's own miss rule.
            return nil
        } else if load > 0, far {
            let coarse = Loads.snap(load * (1 - pct), loadingType: input.loadingType, gym: input.gym, mode: .down)
            down = coarse < load ? coarse : nil
        }
        if let down {
            let what = input.isAssisted ? "Assist up to \(loadText(down))." : "Dropping to \(loadText(down))."
            return judged.result(down, .drop, "\(under) \(what)")
        }
        guard far, !input.isAssisted else { return nil }
        return judged.result(load, .hold, "\(under) It's the lightest: an easier variation fits better.")
    }
}
