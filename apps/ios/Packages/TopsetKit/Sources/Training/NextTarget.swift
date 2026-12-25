// The next target for one slot, ported from packages/training/src/progression/next-target.ts.

/// NextTarget for one slot after a session: the program's rule applied to what
/// was lifted, snapped to what the gym can load, with the deload on top when
/// the coming week is a deload week.
public func nextTarget(_ input: NextTargetInput) -> NextTargetResult {
    let result = NextTarget.baseTarget(input)
    guard let deload = input.deloadNext else { return result }
    // Lighter means less load, or more assistance on an assisted lift.
    let factor = input.isAssisted ? 1 - deload.loadPct / 100 : 1 + deload.loadPct / 100
    let load = result.loadLb.map {
        Loads.snap($0 * factor, loadingType: input.loadingType, gym: input.gym, mode: input.isAssisted ? .up : .down)
    }
    let count = -deload.setsDelta
    let fewer = deload.setsDelta == 0 ? "" : " and \(count) \(deload.setsDelta == -1 ? "set" : "sets") fewer"
    let shown = load.map { loadText($0) } ?? "lighter"
    var deloaded = result
    deloaded.loadLb = load
    deloaded.setsDelta = deload.setsDelta
    deloaded.decision = .deload
    deloaded.because = clip("Deload week: \(shown)\(fewer).")
    return deloaded
}

enum NextTarget {
    static func baseTarget(_ input: NextTargetInput) -> NextTargetResult {
        let applied = input.rule.kind
        if let percent = ofMax(input, applied) { return percent }
        if let measured = timeOrDistance(input, applied) { return measured }
        let last = input.history.first
        if last?.deload ?? false {
            // What the last session before the deload earned, judged as it was then.
            let before = beforeDeload(input)
            var then = input
            then.history = before
            let earned = before.isEmpty ? nil : baseTarget(then).loadLb
            return afterDeload(input, applied, earned: earned)
        }
        let judged = last.map { DoubleProgression.judgedSets($0, scheme: input.prescription.scheme) } ?? []
        if judged.isEmpty { return firstTime(input, applied) }
        let lifted = DoubleProgression.liftedLoad(judged, assisted: input.isAssisted)
        if input.rule != .fixed, let fromE1rm = e1rmLoad(input) {
            return autoregulated(input, lifted: lifted, load: fromE1rm, applied)
        }
        return byRule(input.rule, input, lifted: lifted)
    }

    /// A percent of a max the lifter has set: that, whatever the last session was. The max moves, not the weight.
    private static func ofMax(_ input: NextTargetInput, _ applied: NextTargetResult.RuleApplied) -> NextTargetResult? {
        guard case .percentOfE1RM(let pct, let max?) = input.prescription.target else { return nil }
        let load = Loads.snap(max * pct / 100, loadingType: input.loadingType, gym: input.gym, mode: .down)
        return input.result(
            load: load, input.history.isEmpty ? .firstTime : .hold,
            "\(decimalText(pct))% of your \(loadText(max)) max.", applied)
    }

    /// Holds, carries and cardio: their own rules, or the plan again when the
    /// target does not fit the exercise.
    private static func timeOrDistance(_ input: NextTargetInput, _ applied: NextTargetResult.RuleApplied)
        -> NextTargetResult?
    {
        if input.tracking.isMeasured, let measured = MeasuredProgression.target(input) { return measured }
        let what: String
        switch input.prescription.target {
        case .time(let seconds, _, _): what = timeText(Double(seconds))
        case .distance(let meters, _, _, _): what = "\(Int(roundHalfUp(meters))) m"
        case .load, .percentOfE1RM, .rpe, .bodyweight, .assisted: return nil
        }
        return input.result(load: nil, .hold, "Same \(what) next time.", applied)
    }

    private static func plannedLoad(_ input: NextTargetInput) -> Double? {
        if let current = input.currentLoadLb { return current }
        switch input.prescription.target {
        case .load(let lb): return lb
        case .bodyweight(let added): return added ?? 0
        case .assisted(let help): return help
        case .percentOfE1RM, .rpe, .time, .distance: return nil
        }
    }

    /// The load an e1RM-based target asks for: a percent of e1RM, or the load
    /// that lands the low end of the reps at the top RPE.
    private static func e1rmLoad(_ input: NextTargetInput) -> Double? {
        guard let e1rm = input.e1rmLb else { return nil }
        let prescription = input.prescription
        let raw: Double
        switch prescription.target {
        case .percentOfE1RM(let pct, _):
            raw = e1rm * pct / 100
        case .rpe:
            let top = prescription.rpe?.max ?? 8
            let rir = RPE.isValid(top) ? RPE.repsInReserve(top) : 2
            raw = E1RM.loadForReps(e1rmLb: e1rm, reps: Int(prescription.reps?.min ?? 5), rir: rir)
        case .load, .bodyweight, .time, .distance, .assisted:
            return nil
        }
        return Loads.snap(raw, loadingType: input.loadingType, gym: input.gym, mode: .down)
    }

    private static func firstTime(_ input: NextTargetInput, _ applied: NextTargetResult.RuleApplied) -> NextTargetResult
    {
        // New to this slot, but the lift has an e1RM from elsewhere: say where the load comes from.
        let fromE1rm = e1rmLoad(input)
        if let load = fromE1rm ?? plannedLoad(input) {
            let start = fromE1rm == nil ? "First time." : "Est. max \(loadText(input.e1rmLb ?? 0))."
            return input.result(load: load, .firstTime, "\(start) Start at \(loadText(load)).", applied)
        }
        let effort = decimalText(input.prescription.rpe?.max ?? 8)
        let count = decimalText(input.prescription.reps?.max ?? 8)
        return input.result(
            load: nil, .firstTime, "First time. Pick a weight for \(count) reps at RPE \(effort).", applied)
    }

    private static func fixed(_ input: NextTargetInput, lifted: Double) -> NextTargetResult {
        let load = plannedLoad(input) ?? lifted
        return input.result(load: load, .hold, "Fixed weight: \(loadText(load)) again.", .fixed)
    }

    private static func autoregulated(
        _ input: NextTargetInput,
        lifted: Double,
        load: Double,
        _ applied: NextTargetResult.RuleApplied
    ) -> NextTargetResult {
        let decision: NextTargetResult.Decision = load > lifted ? .addLoad : load < lifted ? .drop : .hold
        let how =
            if case .percentOfE1RM(let pct, _) = input.prescription.target {
                "\(decimalText(pct))% is \(loadText(load))"
            } else {
                "\(loadText(load)) should land your RPE"
            }
        return input.result(load: load, decision, "Est. max \(loadText(input.e1rmLb ?? 0)). \(how).", applied)
    }

    private static func byRule(_ rule: ProgressionRule, _ input: NextTargetInput, lifted: Double) -> NextTargetResult {
        switch rule {
        case .fixed:
            return fixed(input, lifted: lifted)
        case .double:
            guard let last = input.history.first else { return firstTime(input, .double) }
            var doubled = input
            doubled.rule = rule
            return DoubleProgression.next(doubled, last: last)
        case .ai(let fallback):
            // A lift still finding its weight ramps by the rules: the AI proposes reps and RPE, not its load.
            if (input.aiQuietDays ?? aiFallbackDays) >= aiFallbackDays || input.calibrationState != .calibrated {
                return byRule(fallback == .fixed ? .fixed : .double(), input, lifted: lifted)
            }
            let load = plannedLoad(input) ?? lifted
            let who = input.aiName ?? "your AI"
            return input.result(load: load, .hold, "\(loadText(load)) until \(who) sends this week's update.", .ai)
        }
    }

    /// The history from the last session before the deload that has sets to judge; empty with none.
    private static func beforeDeload(_ input: NextTargetInput) -> [Exposure] {
        let scheme = input.prescription.scheme
        guard
            let index = input.history.firstIndex(where: {
                !$0.deload && !DoubleProgression.judgedSets($0, scheme: scheme).isEmpty
            })
        else { return [] }
        return Array(input.history[index...])
    }

    /// The week after a deload: on to the load the last session before it earned (`earned`, that session's own next
    /// target) when that is a step forward, else back to the load lifted then, with the reps past the range it had
    /// reached.
    private static func afterDeload(
        _ input: NextTargetInput, _ applied: NextTargetResult.RuleApplied, earned: Double?
    ) -> NextTargetResult {
        let scheme = input.prescription.scheme
        let before = input.history.first {
            !$0.deload && !DoubleProgression.judgedSets($0, scheme: scheme).isEmpty
        }
        let sets = before.map { DoubleProgression.judgedSets($0, scheme: scheme) } ?? []
        let lifted =
            before.map { _ in DoubleProgression.liftedLoad(sets, assisted: input.isAssisted) } ?? plannedLoad(input)
        guard let lifted else { return firstTime(input, applied) }
        if let earned, input.isAssisted ? earned < lifted : earned > lifted {
            return input.result(
                load: earned, .hold, "Deload done. On to \(loadText(earned)), as earned before it.", applied)
        }
        return input.result(load: lifted, .hold, backFromDeload(input, load: lifted, sets: sets), applied)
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

extension NextTargetInput {
    /// The result for this slot: its prescribed reps and the load, with the reason clipped to one line.
    fileprivate func result(
        load: Double?,
        _ decision: NextTargetResult.Decision,
        _ because: String,
        _ applied: NextTargetResult.RuleApplied
    ) -> NextTargetResult {
        NextTargetResult(
            loadLb: load,
            reps: prescription.reps,
            decision: decision,
            because: clip(because),
            ruleApplied: applied
        )
    }
}
