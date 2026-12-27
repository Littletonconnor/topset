// Reps that grow one set at a time, ported from packages/training/src/progression/oneMoreRep.ts: 6, 6, 6 goes to
// 7, 6, 6, then 7, 7, 6.

extension DoubleProgression {
    /// The set to add a rep to, from 0: the first of those with the fewest, so 18, 15, 14 brings up set 3.
    static func setToGrow(_ sets: [SetInput]) -> Int {
        let reps = repsOf(sets)
        return reps.min().flatMap { reps.firstIndex(of: $0) } ?? 0
    }

    /// A lift done for reps alone, or one whose next load is a big step.
    private static func growsByReps(_ judged: Judged) -> Bool {
        if judged.input.tracking == .reps, judged.load == 0 { return true }
        guard !judged.input.isAssisted, judged.load > 0, let up = nextLoadUp(judged.load, judged.input)
        else { return false }
        return isBig(judged.load, up)
    }

    /// Whether every set was rated easier than the target: they have more than one rep to add.
    private static func feltEasy(_ judged: Judged) -> Bool {
        guard let target = judged.input.prescription.rpe?.max else { return false }
        return judged.sets.allSatisfy { (rpeForTarget($0, judged.input) ?? target) < target }
    }

    /// One more rep, on one set. Nil when the lift adds its reps to every set.
    static func oneMoreRep(_ judged: Judged) -> NextTargetResult? {
        let sets = judged.sets
        guard judged.input.prescription.scheme != .topBackoff, sets.count > 1,
            sets.allSatisfy({ $0.loadLb == sets.first?.loadLb }), growsByReps(judged), !feltEasy(judged)
        else { return nil }
        let set = setToGrow(sets)
        var next = judged.result(judged.load, .addReps, "Hit \(judged.hit). Next, one more rep on set \(set + 1).")
        next.oneMore = set
        return next
    }

    /// Reps past the top on every set at which a reps-only lift leads with adding weight.
    private static let wellPastReps = 5

    /// A bodyweight lift logged as reps alone, at the top: more reps, and adding weight once they run well past it.
    static func onTopRepsOnly(_ judged: Judged) -> NextTargetResult {
        let fewest = repsOf(judged.sets).min() ?? 0
        let top = Int(judged.input.prescription.reps?.max ?? Double(fewest))
        let set = setToGrow(judged.sets)
        let because =
            fewest >= top + wellPastReps
            ? "Hit \(judged.hit), well past \(top). Add weight next time, or aim for \(fewest + 1)."
            : "Hit \(judged.hit). Next, one more rep on set \(set + 1), or add weight."
        var next = judged.result(judged.load, .addReps, because)
        next.oneMore = set
        return next
    }
}
