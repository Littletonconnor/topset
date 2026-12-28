/// A weight that looks mistyped: 1,850 for 185. The set is logged as typed,
/// and its weight counts for nothing until the lifter fixes or confirms it,
/// so a slip never becomes a best or next time's target.
public enum LoadInDoubt {
    /// How far past the lift's best a set has to read, well above the 15% a good day can bring.
    static let jump = 1.5
    /// And by at least this much weight, so 10 lb dumbbells going to 20 are never asked about.
    public static let leastLb = 25.0

    /// True when a set's weight is far past anything the lift has shown.
    /// - Parameter bestLb: the lift's best estimated 1RM without this set; nil when nothing says.
    public static func looksMistyped(_ set: SetInput, traits: ExerciseTraits, bestLb: Double?) -> Bool {
        guard set.type.isWork, traits.tracking == .weightReps, traits.loadingType != .bodyweight,
            let load = set.loadLb, let bestLb, bestLb > 0
        else { return false }
        // Too many reps for an estimate still leaves the weight itself to go by.
        let shown = E1RM.best([set], tracking: traits.tracking, loadingType: traits.loadingType)?.e1rmLb ?? load
        return max(shown, load) > bestLb * jump && load >= bestLb + leastLb
    }

    /// One lift's sets as the math reads them, ported from packages/training/src/loadInDoubt.ts. A weight in doubt
    /// isn't known: its set keeps the reps and effort and leaves the weight out. When every working set is in doubt
    /// nothing says what was lifted, so those sets are left out like warm-ups.
    public static func counted(_ sets: [(input: SetInput, inDoubt: Bool)]) -> [SetInput] {
        let known = sets.contains { $0.input.type.isWork && !$0.inDoubt }
        return sets.map { set in
            guard set.inDoubt else { return set.input }
            var counted = set.input
            counted.loadLb = nil
            if !known { counted.type = .warmup }
            return counted
        }
    }
}
