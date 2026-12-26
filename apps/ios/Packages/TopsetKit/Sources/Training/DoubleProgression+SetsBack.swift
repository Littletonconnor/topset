// A load that is too much for every set, on kit with no small step down, ported from
// packages/training/src/progression/setsBack.ts: the first sets that hold it stay, or every set goes to the load the
// others were eased to.

extension DoubleProgression {
    /// Misses in a row at one load with no reps gained: fewer sets on it, or none. Nil when the load holds.
    static func fewerHeavySets(_ judged: Judged) -> NextTargetResult? {
        keepFirstSets(judged) ?? backToEased(judged)
    }

    /// The first sets that hold the load stay on it and the rest go a big step down. Nil when set 1 can't hold it.
    private static func keepFirstSets(_ judged: Judged) -> NextTargetResult? {
        let input = judged.input
        let step = Loads.step(for: input.loadingType, steps: input.steps, prescriptionStepLb: input.prescription.stepLb)
        let down = Loads.snap(judged.load - step, loadingType: input.loadingType, gym: input.gym, mode: .down)
        let got = repsOf(judged.sets)
        // A rep or two short, reps do the work where they are.
        guard !input.isAssisted, let reps = turnReps(judged), isBig(down, judged.load),
            let first = got.first, Double(first) >= startingReps(reps).min,
            let fewest = got.min(), Double(fewest) <= reps.min - Double(farShort)
        else { return nil }
        let count = max(1, got.firstIndex { Double($0) < reps.min } ?? 1)
        let stay = "\(firstText(count)) stay\(count == 1 ? "s" : "") at \(loadLabel(judged.load))"
        return turn(
            judged, reps, Split(count: count, load: down, up: judged.load),
            (.drop, "Hit \(judged.hit). \(stay), the rest go to \(loadText(down))."))
    }

    /// Set 1 fell far short and the others were eased: every set goes to the load they were eased to.
    private static func backToEased(_ judged: Judged) -> NextTargetResult? {
        let heavy = repsOf(judged.sets.filter { ($0.loadLb ?? 0) == judged.load })
        guard !judged.input.isAssisted, let reps = judged.input.prescription.reps,
            let eased = judged.sets.first(where: { ($0.loadLb ?? 0) < judged.load })?.loadLb, tooFew(heavy, reps)
        else { return nil }
        let said = "\(firstText(heavy.count)) got \(repList(heavy)) at \(loadLabel(judged.load)), twice running."
        return judged.result(eased, .drop, "\(said) Back to \(loadText(eased)).")
    }
}
