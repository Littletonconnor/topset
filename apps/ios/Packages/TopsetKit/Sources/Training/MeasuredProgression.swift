// Next targets for exercises measured in time or distance: holds, weighted
// holds, carries and cardio, ported from
// packages/training/src/progression/measured.ts. Double progression on the
// measure: climb through the range, then add load where the type has one.
// Cardio repeats last time.

enum MeasuredProgression {
    /// A hold climbs this many seconds a session until it reaches the top of its range.
    static let holdStepS = 5.0

    enum Measure {
        case seconds
        case distance
    }

    struct Plan {
        let measure: Measure
        let range: Bounds
        let loadLb: Double?
    }

    /// What one judgement reads: the input, its plan, the sets judged and the distance scale.
    struct Context {
        let input: NextTargetInput
        let plan: Plan
        let sets: [SetInput]
        let scale: DistanceUnit

        func value(_ set: SetInput) -> Double? {
            plan.measure == .seconds ? set.seconds(for: input.tracking) : set.distanceM
        }

        func words(_ value: Double) -> String {
            plan.measure == .seconds ? timeText(value) : scale.text(value)
        }

        /// The result's shared fields, with the measure's next range and the load.
        func result(
            _ range: Bounds,
            load: Double?,
            _ decision: NextTargetResult.Decision,
            _ because: String
        ) -> NextTargetResult {
            var result = NextTargetResult(
                loadLb: load,
                reps: input.prescription.reps,
                decision: decision,
                because: clip(because),
                ruleApplied: applied
            )
            switch plan.measure {
            case .seconds: result.seconds = range
            case .distance: result.distanceM = range
            }
            return result
        }

        private var applied: NextTargetResult.RuleApplied {
            switch input.rule {
            case .double: .double
            case .fixed: .fixed
            case .ai(let fallback): fallback == .fixed ? .fixed : .double
            }
        }
    }

    static func plan(_ input: NextTargetInput) -> Plan? {
        switch input.prescription.target {
        case .time(let seconds, let maxSeconds, let loadLb) where input.tracking != .weightDistance:
            let min = Double(seconds)
            return Plan(
                measure: .seconds, range: Bounds(min: min, max: max(min, Double(maxSeconds ?? seconds))), loadLb: loadLb
            )
        case .distance(let meters, let maxMeters, let loadLb, _)
        where input.tracking == .weightDistance || input.tracking == .distanceTime:
            return Plan(
                measure: .distance, range: Bounds(min: meters, max: max(meters, maxMeters ?? meters)), loadLb: loadLb)
        default:
            return nil
        }
    }

    /// The next target for a measured exercise, or nil when its target is not a time or distance.
    static func target(_ input: NextTargetInput) -> NextTargetResult? {
        guard let plan = plan(input) else { return nil }
        let last = input.history.first { !$0.deload }
        let scale = input.distanceUnit ?? .short
        let all = Context(input: input, plan: plan, sets: last?.sets ?? [], scale: scale)
        let sets = all.sets.filter { ($0.type == .working || $0.type == .failure) && (all.value($0) ?? 0) > 0 }
        let context = Context(input: input, plan: plan, sets: sets, scale: scale)
        if input.rule == .fixed || sets.isEmpty { return asPlanned(context) }
        return input.tracking == .distanceTime ? cardio(context) : climb(context)
    }

    private static func cardioSeconds(_ set: SetInput) -> Double {
        set.seconds(for: .distanceTime) ?? .infinity
    }

    /// Cardio: the next target repeats last time's farthest piece, and the fastest at that distance.
    private static func cardio(_ context: Context) -> NextTargetResult {
        let best = context.sets.dropFirst().reduce(context.sets[0]) { kept, next in
            let (keptM, nextM) = (kept.distanceM ?? 0, next.distanceM ?? 0)
            return nextM > keptM || (nextM == keptM && cardioSeconds(next) < cardioSeconds(kept)) ? next : kept
        }
        let time = best.seconds(for: .distanceTime)
        if let metres = best.distanceM, metres > 0 {
            let beat = time.map { " Beat \(timeText($0))." } ?? ""
            var result = context.result(
                context.plan.range, load: context.plan.loadLb, .hold,
                "Same \(context.scale.text(metres)) next time.\(beat)")
            result.distanceM = Bounds(min: metres, max: metres)
            result.seconds = time.map { Bounds(min: $0, max: $0) }
            return result
        }
        let held = time ?? context.plan.range.min
        var result = context.result(
            context.plan.range, load: context.plan.loadLb, .hold, "Same \(timeText(held)) next time.")
        result.distanceM = nil
        result.seconds = Bounds(min: held, max: held)
        return result
    }

    /// At the top of the range on every set: add load where there is one, else hold at the top.
    private static func atTop(_ context: Context, load: Double?, verb: String) -> NextTargetResult {
        let range = context.plan.range
        let top = context.words(range.max)
        if let effort = context.input.prescription.rpe,
            context.sets.contains(where: { (DoubleProgression.ratedRpe($0) ?? 0) > effort.max })
        {
            return context.result(
                range, load: load, .hold, "\(verb) \(top) above RPE \(decimalText(effort.max)). Same next time.")
        }
        if let load, let up = DoubleProgression.nextLoadUp(load, context.input) {
            return context.result(
                range, load: up, .addLoad, "\(verb) \(top) on every set. Adding \(loadLabel(up - load)).")
        }
        let harder = context.plan.measure == .seconds ? "Try a harder hold." : "Add weight next time."
        return context.result(
            Bounds(min: range.max, max: range.max), load: load, .hold, "\(verb) \(top) on every set. \(harder)")
    }

    /// Holds and carries: climb through the range, then add load where there is one.
    private static func climb(_ context: Context) -> NextTargetResult {
        let range = context.plan.range
        let values = context.sets.map { context.value($0) ?? 0 }
        let lowest = values.min() ?? 0
        let loads = context.sets.compactMap(\.loadLb)
        let fromSets = loads.max() ?? context.plan.loadLb
        let load = context.input.tracking == .time ? nil : fromSets
        let verb = context.plan.measure == .seconds ? "Held" : "Carried"
        if lowest >= range.max { return atTop(context, load: load, verb: verb) }
        let held = values.map { context.words($0) }.joined(separator: ", ")
        if lowest < range.min {
            return context.result(
                range, load: load, .hold, "\(verb) \(held), under \(context.words(range.min)). Same next time.")
        }
        let step = context.plan.measure == .seconds ? holdStepS : max(1, (range.max - range.min) / 2)
        let next = min(range.max, lowest + step)
        let decision: NextTargetResult.Decision = context.plan.measure == .seconds ? .addTime : .addDistance
        return context.result(
            Bounds(min: next, max: range.max), load: load, decision, "\(verb) \(held). Aim for \(context.words(next)).")
    }

    /// A fixed rule, or no sets to judge: the plan as written.
    private static func asPlanned(_ context: Context) -> NextTargetResult {
        let first = context.sets.isEmpty && context.input.rule != .fixed
        let what = context.words(context.plan.range.min)
        return context.result(
            context.plan.range, load: context.plan.loadLb, first ? .firstTime : .hold,
            first ? "First time. Aim for \(what)." : "Fixed: \(what) again.")
    }
}
