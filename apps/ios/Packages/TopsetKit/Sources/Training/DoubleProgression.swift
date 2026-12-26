// Double progression, ported from packages/training/src/progression/double.ts.

/// Whether a lift progresses linearly: a new lifter's barbell compound adds
/// load every session it can.
public func linearFor(experience: String?, loadingType: LoadingType, compound: Bool) -> Bool {
    experience == "new" && loadingType == .barbell && compound
}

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

    /// Sets of more reps than this are judged by reps alone: RPE is unreliable that far from failure.
    static let rpeMaxReps = 15

    /// A set's RPE when it says something: rated, and not a long set judged by reps.
    static func ratedRpe(_ set: SetInput) -> Double? {
        guard let rpe = set.rpe, (set.reps ?? 0) <= rpeMaxReps else { return nil }
        return rpe
    }

    /// A set's RPE net of reps past the top of the range: each extra rep is a
    /// rep the target didn't ask for, so 12 reps at RPE 10 against 8–10 @ 8
    /// reads as RPE 8. The rating is read through the lifter's rating offset
    /// first. Nil when the set has no rating that counts.
    static func rpeForTarget(_ set: SetInput, _ input: NextTargetInput) -> Double? {
        guard let logged = ratedRpe(set) else { return nil }
        let rated = RatingOffset.corrected(logged, applied: input.ratingOffset)
        guard let top = input.prescription.reps?.max else { return rated }
        return rated - max(0, Double(set.reps ?? 0) - top)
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
        return sets.allSatisfy { (rpeForTarget($0, input) ?? 0) <= rpe.max } ? .top : .heavy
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

    /// Linear progression reads every set at the bottom of the range or
    /// better, at or under the RPE target, as the top.
    static func linearOutcome(_ judged: Outcome, _ input: NextTargetInput, _ sets: [SetInput]) -> Outcome {
        guard input.linear, judged == .inRange else { return judged }
        guard let top = input.prescription.rpe?.max else { return .top }
        return sets.allSatisfy { (rpeForTarget($0, input) ?? 0) <= top } ? .top : judged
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
        if let split = onSplit(judged, planned: plannedBefore(input, sets)) { return split }
        let judgedOutcome = linearOutcome(outcome(sets, input), input, sets)
        if judgedOutcome != .top, judgedOutcome != .short, let stalled = onStall(judged) { return stalled }
        switch judgedOutcome {
        case .top: return onTop(judged)
        case .inRange: return onInRange(judged)
        case .heavy: return onHeavy(judged)
        case .short: return onShort(judged)
        case .miss: return onMiss(judged)
        }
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
        if action != .hold, streak >= limit, let dropped = dropAfterMisses(judged, action: action, streak: streak) {
            return dropped
        }
        if streak >= 2, !gainingReps(judged, streak: streak), let fewer = fewerHeavySets(judged) { return fewer }
        if streak >= outOfReachMisses, !gainingReps(judged, streak: streak),
            let lighter = outOfReach(judged, streak: streak)
        {
            return lighter
        }
        let because =
            streak >= 2
            ? "Under \(minimum) \(times(streak)) at \(load). Holding \(load)."
            : "Hit \(judged.hit), under \(minimum). Same \(load) next time."
        return judged.result(judged.load, .hold, because)
    }

    /// Too many misses in a row: drop 5 or 10%, or add that much assistance.
    /// Nil when the drop is a big kit step: the load holds.
    private static func dropAfterMisses(
        _ judged: Judged,
        action: ProgressionRule.MissAction,
        streak: Int
    ) -> NextTargetResult? {
        let input = judged.input
        let pct = action == .drop5 ? 0.05 : 0.1
        let lighter =
            input.isAssisted
            ? Loads.snap(judged.load * (1 + pct), loadingType: input.loadingType, gym: input.gym, mode: .up)
            : Loads.lighter(judged.load, by: pct, loadingType: input.loadingType, gym: input.gym)
        guard let dropped = lighter else { return nil }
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
    static func nextLoadUp(_ load: Double, _ input: NextTargetInput) -> Double? {
        let step = Loads.step(for: input.loadingType, steps: input.steps, prescriptionStepLb: input.prescription.stepLb)
        if input.isAssisted {
            let next = max(0, Loads.snap(load - step, loadingType: input.loadingType, gym: input.gym))
            return next < load ? next : nil
        }
        var next = Loads.snap(load + step, loadingType: input.loadingType, gym: input.gym)
        if next <= load { next = Loads.snap(load + step, loadingType: input.loadingType, gym: input.gym, mode: .up) }
        return next > load ? next : nil
    }

    static func times(_ count: Int) -> String {
        count == 2 ? "twice" : "\(count) times"
    }
}
