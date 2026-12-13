// Double progression, ported from packages/training/src/progression/double.ts.

enum DoubleProgression {
    /// The sets it judges: work sets, or just the top set for top + back-off.
    static func judgedSets(_ exposure: Exposure, scheme: Scheme) -> [SetInput] {
        let work = exposure.sets.filter { ($0.type == .working || $0.type == .failure) && $0.reps != nil }
        guard scheme == .topBackoff, let first = work.first else { return work }
        let top = work.dropFirst().reduce(first) { ($1.loadLb ?? 0) > ($0.loadLb ?? 0) ? $1 : $0 }
        return [top]
    }

    /// The load lifted. For assisted sets that is the least assistance (the hardest set).
    static func liftedLoad(_ sets: [SetInput], assisted: Bool) -> Double {
        let loads = sets.map { $0.loadLb ?? 0 }
        return (assisted ? loads.min() : loads.max()) ?? 0
    }

    /// top: every set at the top of the range, effort in range. heavy: top reps but above the RPE range.
    enum Outcome {
        case top, heavy, inRange, short, miss
    }

    static func outcome(_ sets: [SetInput], _ input: NextTargetInput) -> Outcome {
        let prescription = input.prescription
        guard let reps = prescription.reps, !sets.isEmpty else { return .short }
        let hit = sets.map { Double($0.reps ?? 0) }
        if hit.contains(where: { $0 < reps.min }) { return .miss }
        if prescription.scheme != .topBackoff, sets.count < prescription.sets { return .short }
        if !hit.allSatisfy({ $0 >= reps.max }) { return .inRange }
        guard let rpe = prescription.rpe else { return .top }
        return sets.allSatisfy { ($0.rpe ?? 0) <= rpe.max || $0.rpe == nil } ? .top : .heavy
    }

    /// What the last exposure showed, shared by every outcome below.
    struct Judged {
        let input: NextTargetInput
        let sets: [SetInput]
        let load: Double
        /// The reps hit, as the voice writes them: "8, 8, 7".
        let hit: String

        func result(_ load: Double?, _ decision: NextTargetResult.Decision, _ because: String) -> NextTargetResult {
            NextTargetResult(
                loadLb: load,
                reps: input.prescription.reps,
                decision: decision,
                because: clip(because),
                ruleApplied: .double
            )
        }
    }

    /// Double progression for one slot, given that `last` is a judged, non-deload exposure.
    static func next(_ input: NextTargetInput, last: Exposure) -> NextTargetResult {
        let sets = judgedSets(last, scheme: input.prescription.scheme)
        let judged = Judged(
            input: input,
            sets: sets,
            load: liftedLoad(sets, assisted: input.isAssisted),
            hit: repList(sets.map { $0.reps ?? 0 })
        )
        switch outcome(sets, input) {
        case .top: return onTop(judged)
        case .inRange: return onInRange(judged)
        case .heavy: return onHeavy(judged)
        case .short: return onShort(judged)
        case .miss: return onMiss(judged)
        }
    }

    private static func onTop(_ judged: Judged) -> NextTargetResult {
        let load = judged.load
        // A bodyweight lift logged as reps alone earns more reps, never a load
        // the lifter didn't choose to add.
        if judged.input.tracking == .reps, load == 0 {
            let more = (judged.sets.map { $0.reps ?? 0 }.min() ?? 0) + 1
            return judged.result(
                load, .addReps, "Hit \(judged.hit). Aim for \(more) on every set, or add weight when you want it.")
        }
        guard let up = nextLoadUp(load, judged.input) else {
            return judged.result(load, .hold, "Hit \(judged.hit). \(loadText(load)) is the heaviest here, so hold.")
        }
        let change =
            judged.input.isAssisted ? "Assist down to \(loadText(up))." : "Adding \(loadLabel(up - load))."
        return judged.result(up, .addLoad, "Hit \(judged.hit). \(change)")
    }

    private static func onInRange(_ judged: Judged) -> NextTargetResult {
        let goal = judged.input.prescription.reps.map { " Aim for \(decimalText($0.max)) on every set." } ?? ""
        return judged.result(judged.load, .addReps, "Hit \(judged.hit).\(goal)")
    }

    private static func onHeavy(_ judged: Judged) -> NextTargetResult {
        let top = judged.input.prescription.rpe?.max ?? 10
        let felt = judged.sets.map { $0.rpe ?? 0 }.max() ?? 0
        let load = loadText(judged.load)
        let because = "Hit \(judged.hit) at RPE \(decimalText(felt)). Same \(load) until it's RPE \(decimalText(top))."
        return judged.result(judged.load, .hold, because)
    }

    private static func onShort(_ judged: Judged) -> NextTargetResult {
        let planned = judged.input.prescription.sets
        let because = "Did \(judged.sets.count) of \(planned) sets. Same \(loadText(judged.load)) next time."
        return judged.result(judged.load, .hold, because)
    }

    private static func onMiss(_ judged: Judged) -> NextTargetResult {
        var (limit, action) = (2, ProgressionRule.MissAction.hold)
        if case .double(let ruleLimit, let ruleAction) = judged.input.rule { (limit, action) = (ruleLimit, ruleAction) }
        let minimum = decimalText(judged.input.prescription.reps?.min ?? 0)
        let load = loadText(judged.load)
        let streak = missStreak(judged)
        if action != .hold, streak >= limit { return dropAfterMisses(judged, action: action, streak: streak) }
        let because =
            streak >= 2
            ? "Under \(minimum) \(times(streak)) at \(load). Holding \(load)."
            : "Hit \(judged.hit), under \(minimum). Same \(load) next time."
        return judged.result(judged.load, .hold, because)
    }

    /// Too many misses in a row: drop 5 or 10%, or add that much assistance.
    private static func dropAfterMisses(
        _ judged: Judged,
        action: ProgressionRule.MissAction,
        streak: Int
    ) -> NextTargetResult {
        let input = judged.input
        let pct = action == .drop5 ? 0.05 : 0.1
        let target = input.isAssisted ? judged.load * (1 + pct) : judged.load * (1 - pct)
        let mode: Loads.SnapMode = input.isAssisted ? .up : .down
        let dropped = Loads.snap(target, loadingType: input.loadingType, gym: input.gym, mode: mode)
        let what = input.isAssisted ? "Assist up to \(loadText(dropped))." : "Dropping to \(loadText(dropped))."
        let minimum = decimalText(input.prescription.reps?.min ?? 0)
        let because = "Under \(minimum) \(times(streak)) at \(loadText(judged.load)). \(what)"
        return judged.result(dropped, .drop, because)
    }

    /// Consecutive recent non-deload exposures that missed the bottom of the range at this load.
    private static func missStreak(_ judged: Judged) -> Int {
        let input = judged.input
        var streak = 0
        for exposure in input.history where !exposure.deload {
            let sets = judgedSets(exposure, scheme: input.prescription.scheme)
            guard !sets.isEmpty, liftedLoad(sets, assisted: input.isAssisted) == judged.load else { break }
            guard outcome(sets, input) == .miss else { break }
            streak += 1
        }
        return streak
    }

    /// The next load up this gym can load, or nil at the top of the rack.
    private static func nextLoadUp(_ load: Double, _ input: NextTargetInput) -> Double? {
        let step = Loads.step(for: input.loadingType, steps: input.steps, prescriptionStepLb: input.prescription.stepLb)
        if input.isAssisted {
            let next = max(0, Loads.snap(load - step, loadingType: input.loadingType, gym: input.gym))
            return next < load ? next : nil
        }
        var next = Loads.snap(load + step, loadingType: input.loadingType, gym: input.gym)
        if next <= load { next = Loads.snap(load + step, loadingType: input.loadingType, gym: input.gym, mode: .up) }
        return next > load ? next : nil
    }

    private static func times(_ count: Int) -> String {
        count == 2 ? "twice" : "\(count) times"
    }
}
