// The week after a deload, ported from packages/training/src/progression/afterDeload.ts.

extension NextTarget {
    /// The history from the last session before the deload that has sets to judge; empty with none.
    static func beforeDeload(_ input: NextTargetInput) -> [Exposure] {
        let scheme = input.prescription.scheme
        guard
            let index = input.history.firstIndex(where: {
                !$0.deload && !DoubleProgression.judgedSets($0, scheme: scheme).isEmpty
            })
        else { return [] }
        return Array(input.history[index...])
    }

    /// The week after a deload: on to the load the last session before it earned (`before`, that session's own next
    /// target) when that is a step forward, else back to the load lifted then, with the reps past the range it had
    /// reached.
    static func afterDeload(
        _ input: NextTargetInput, _ applied: NextTargetResult.RuleApplied, before: NextTargetResult?
    ) -> NextTargetResult {
        if let before, let first = before.firstSets { return stillSplit(before, first) }
        let sets =
            beforeDeload(input).first.map {
                DoubleProgression.judgedSets($0, scheme: input.prescription.scheme)
            } ?? []
        let lifted =
            sets.isEmpty
            ? plannedLoad(input)
            : sentBack(input, sets, before) ?? DoubleProgression.liftedLoad(sets, assisted: input.isAssisted)
        guard let lifted else { return firstTime(input, applied) }
        if let earned = before?.loadLb, input.isAssisted ? earned < lifted : earned > lifted {
            return input.result(
                load: earned, .hold, "Deload done. On to \(loadText(earned)), as earned before it.", applied)
        }
        return input.result(load: lifted, .hold, backFromDeload(input, load: lifted, sets: sets), applied)
    }

    /// Set 1 fell far short at the next load and every set was sent back down before the deload: the load to go back
    /// to.
    private static func sentBack(_ input: NextTargetInput, _ sets: [SetInput], _ before: NextTargetResult?) -> Double? {
        let heaviest = sets.map { $0.loadLb ?? 0 }.max() ?? 0
        let heavy = sets.filter { ($0.loadLb ?? 0) == heaviest }
        guard let reps = input.prescription.reps, heavy.count < sets.count, let before, before.decision == .drop,
            DoubleProgression.tooFew(DoubleProgression.repsOf(heavy), reps)
        else { return nil }
        return before.loadLb
    }

    /// "Deload done. Set 1 at 20, the rest at 15.": the lift goes on where it was.
    private static func stillSplit(_ before: NextTargetResult, _ first: FirstSets) -> NextTargetResult {
        var next = before
        let rest = loadText(before.loadLb ?? 0)
        next.decision = .hold
        next.because = clip(
            "Deload done. \(DoubleProgression.firstText(first.sets)) at \(loadText(first.loadLb)), the rest at \(rest)."
        )
        return next
    }

    /// What to say after a deload: back to the load before it, and to the reps
    /// past the top of the range that every set had reached. A bodyweight lift
    /// logged as reps has no load to name, only reps.
    private static func backFromDeload(_ input: NextTargetInput, load: Double, sets: [SetInput]) -> String {
        let top = input.prescription.reps?.max
        let fewest = sets.map { $0.reps ?? 0 }.min() ?? 0
        if input.tracking == .reps, load == 0, let top {
            return "Deload done. Aim for \(decimalText(Swift.max(Double(fewest), top))) on every set."
        }
        guard let top, Double(fewest) > top else { return "Deload done. Back to \(loadText(load))." }
        return "Deload done. Back to \(loadText(load)). Aim for \(fewest) on every set."
    }
}
