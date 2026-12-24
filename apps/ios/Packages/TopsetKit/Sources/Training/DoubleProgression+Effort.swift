// Double progression that reads effort, ported from
// packages/training/src/progression/effort.ts. Top reps earn load, and once
// the lifter's ratings are trusted, two or more RPE points of room earn two
// steps while two or more points too hard take load off. A step over 10% of
// the load waits for two extra reps. Each session's rise is capped.

extension DoubleProgression {
    /// Sessions with a set at RPE 9 or 10 before this lift's ratings move load.
    static let trustedSessions = 4
    /// Ratings within this many points of target count as on target until trusted.
    static let untrustedTolerance = 2.0
    static let perPoint = 0.04
    static let maxDrop = 0.2
    static let bigStep = 0.1
    static let bigStepExtraReps = 2
    /// Rated sessions at a load that must each read too hard before top reps above the RPE range drop it.
    static let heavySessions = 3
    /// A dumbbell step over this share of the load points the lifter to their gym's dumbbell steps.
    static let hugeStep = 0.25

    /// Whether this lift's ratings are practised enough to move load: 4 sessions with a set at RPE 9+.
    static func trustedRatings(_ judged: Judged) -> Bool {
        let near = judged.input.history.filter { exposure in
            !exposure.deload && exposure.sets.contains { $0.type != .warmup && ($0.rpe ?? 0) >= 9 }
        }
        return near.count >= trustedSessions
    }

    /// Same-load, non-deload exposures from the most recent back, while the load holds.
    static func atThisLoad(_ judged: Judged, limit: Int) -> [[SetInput]] {
        let input = judged.input
        var found: [[SetInput]] = []
        for exposure in input.history where !exposure.deload {
            let sets = judgedSets(exposure, scheme: input.prescription.scheme)
            guard !sets.isEmpty, liftedLoad(sets, assisted: input.isAssisted) == judged.load, found.count < limit
            else { break }
            found.append(sets)
        }
        return found
    }

    /// Points of room under the RPE target (negative: over it), the median of
    /// the last 2–3 rated sessions at this load, with reps past the top
    /// counted as room. Nil with fewer than 2.
    static func effortRoom(_ judged: Judged) -> Double? {
        let rooms = effortRooms(judged)
        guard rooms.count >= 2 else { return nil }
        return median(rooms)
    }

    /// Points of room under the RPE target (negative: over it) in each of the last 3 rated sessions at this load,
    /// newest first, with reps past the top counted as room.
    static func effortRooms(_ judged: Judged) -> [Double] {
        guard let top = judged.input.prescription.rpe?.max else { return [] }
        return atThisLoad(judged, limit: 3).compactMap { sets in
            sets.compactMap { rpeForTarget($0, judged.input) }.max().map { top - $0 }
        }
    }

    private static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }

    /// The most a load may rise in one session: 5% once calibrated, 10% before.
    private static func cap(_ judged: Judged) -> Double {
        judged.input.calibrationState == .calibrated ? 0.05 : 0.1
    }

    private static func adding(_ judged: Judged, _ up: Double, felt: String) -> NextTargetResult {
        let change = judged.input.isAssisted ? assistDown(up) : "Adding \(loadLabel(up - judged.load))."
        return judged.result(up, .addLoad, "Hit \(judged.hit)\(felt). \(change)")
    }

    /// "Assist down to 45.", or "No assist next time." once the assist is all gone.
    private static func assistDown(_ up: Double) -> String {
        up <= 0 ? "No assist next time." : "Assist down to \(loadText(up))."
    }

    /// Whether an earlier try at `up`, among the sessions Topset reads, missed the bottom of the range.
    private static func triedBefore(_ judged: Judged, _ up: Double) -> Bool {
        let input = judged.input
        return input.history.contains { exposure in
            let sets = exposure.deload ? [] : judgedSets(exposure, scheme: input.prescription.scheme)
            return !sets.isEmpty && liftedLoad(sets, assisted: input.isAssisted) == up && outcome(sets, input) == .miss
        }
    }

    /// A step over 10% of the load waits until every set beats the top of the
    /// range by two reps, four once a try at that load has missed, so a lifter
    /// doesn't cycle between two dumbbells.
    private static func waitForBigStep(_ judged: Judged, _ up: Double) -> NextTargetResult? {
        let load = judged.load
        let top = Int(judged.input.prescription.reps?.max ?? 0)
        let fewest = judged.sets.map { $0.reps ?? 0 }.min() ?? 0
        guard !judged.input.linear, !judged.input.isAssisted, load > 0, (up - load) / load > bigStep else { return nil }
        let aim = top + bigStepExtraReps * (triedBefore(judged, up) ? 2 : 1)
        guard fewest < aim else { return nil }
        // A dumbbell jump of over a quarter: the rack may have smaller steps than You › Units and equipment says.
        let gym = judged.input.loadingType == .dumbbell && (up - load) / load > hugeStep
        let hint = gym ? ", or check your dumbbell steps" : ""
        return judged.result(
            load, .addReps, "Hit \(judged.hit). Aim for \(aim) before adding \(loadLabel(up - load))\(hint).")
    }

    /// Two steps when trusted ratings show two or more points of room, within the session cap.
    private static func twoSteps(_ judged: Judged, _ up: Double) -> NextTargetResult? {
        guard !judged.input.isAssisted, let room = effortRoom(judged), room >= 2, trustedRatings(judged),
            let twice = nextLoadUp(up, judged.input), twice <= judged.load * (1 + cap(judged))
        else { return nil }
        let felt = (judged.input.prescription.rpe?.max ?? 0) - room
        return adding(judged, twice, felt: " at RPE \(decimalText(felt))")
    }

    /// Two steps when the lift's own pace since the last session covers both, within the session cap.
    private static func paceSteps(_ judged: Judged, _ up: Double) -> NextTargetResult? {
        let input = judged.input
        let load = judged.load
        guard !input.isAssisted, let pct = input.pacePctPerWeek, pct > 0, input.history.count >= 2,
            let twice = nextLoadUp(up, input)
        else { return nil }
        let days = LocalDay.daysBetween(input.history[1].localDate, input.history[0].localDate)
        let gained = load * pct / 100 * (Double(days) / 7)
        guard twice - load <= gained, twice <= load * (1 + cap(judged)) else { return nil }
        return judged.result(twice, .addLoad, "Hit \(judged.hit). Climbing fast, so adding \(loadLabel(twice - load)).")
    }

    /// Reps past the top on every set at which a reps-only lift leads with adding weight.
    static let wellPastReps = 5

    /// More reps, and adding weight once the reps run well past the range.
    private static func onTopRepsOnly(_ judged: Judged) -> NextTargetResult {
        let fewest = judged.sets.map { $0.reps ?? 0 }.min() ?? 0
        let top = Int(judged.input.prescription.reps?.max ?? Double(fewest))
        let because =
            fewest >= top + wellPastReps
            ? "Hit \(judged.hit), well past \(top). Add weight next time, or aim for \(fewest + 1)."
            : "Hit \(judged.hit). Aim for \(fewest + 1) on every set, or add weight when you want it."
        return judged.result(judged.load, .addReps, because)
    }

    /// Top reps: one step, two with trusted room to spare or a fast pace, reps first when the step is big.
    static func onTop(_ judged: Judged) -> NextTargetResult {
        let load = judged.load
        // A bodyweight lift logged as reps alone earns more reps, never a load
        // the lifter didn't choose to add.
        if judged.input.tracking == .reps, load == 0 {
            return onTopRepsOnly(judged)
        }
        // An assisted lift with no help left: the next step is the lift on its own.
        if judged.input.isAssisted, load <= 0 {
            return judged.result(0, .hold, "Hit \(judged.hit) with no help. Try the bodyweight version next time.")
        }
        guard let up = nextLoadUp(load, judged.input) else {
            return judged.result(load, .hold, "Hit \(judged.hit). \(loadText(load)) is the heaviest here, so hold.")
        }
        return waitForBigStep(judged, up) ?? twoSteps(judged, up) ?? paceSteps(judged, up)
            ?? adding(judged, up, felt: "")
    }

    private static func hardest(_ judged: Judged) -> Double {
        judged.sets.map { ratedRpe($0) ?? 0 }.max() ?? 0
    }

    /// The hardest set's RPE net of reps past the top of the range.
    private static func hardestForTarget(_ judged: Judged) -> Double {
        judged.sets.map { rpeForTarget($0, judged.input) ?? 0 }.max() ?? 0
    }

    /// Two or more points too hard with trusted ratings: the load that fits. By the median of recent sessions, or
    /// with `every`, only once each of the last 3 rated sessions at this load reads that hard, by the least hard.
    private static func tooHard(_ judged: Judged, every: Bool = false) -> Double? {
        guard !judged.input.isAssisted, trustedRatings(judged) else { return nil }
        let rooms = effortRooms(judged)
        guard rooms.count >= (every ? heavySessions : 2) else { return nil }
        let room = every ? (rooms.max() ?? 0) : median(rooms)
        guard room <= -2 else { return nil }
        let pct = min(perPoint * (-room).rounded(.down), maxDrop)
        let input = judged.input
        return Loads.lighter(judged.load, by: pct, loadingType: input.loadingType, gym: input.gym)
    }

    private static func dropping(_ judged: Judged, _ load: Double) -> NextTargetResult {
        let felt = decimalText(hardest(judged))
        return judged.result(load, .drop, "Hit \(judged.hit) at RPE \(felt). Dropping to \(loadText(load)).")
    }

    /// Whether a later set was lifted lighter: the load was eased during the
    /// workout, so not every set held it.
    private static func eased(_ judged: Judged) -> Bool {
        let loads = judged.sets.map { $0.loadLb ?? 0 }
        return zip(loads, loads.dropFirst()).contains { judged.input.isAssisted ? $1 > $0 : $1 < $0 }
    }

    /// Top reps above the RPE range: moves on reps until ratings are trusted, then holds, and drops once each of three
    /// sessions at this load reads too hard. Every rep was made, so hard days may just be a bad week, and dropping on
    /// them makes loads bounce. A load eased partway earned no step, trusted or not: the reps that hit the top were
    /// lifted lighter.
    static func onHeavy(_ judged: Judged) -> NextTargetResult {
        let top = judged.input.prescription.rpe?.max ?? 10
        if !trustedRatings(judged), !eased(judged), hardestForTarget(judged) - top <= untrustedTolerance {
            return onTop(judged)
        }
        if let lighter = tooHard(judged, every: true) { return dropping(judged, lighter) }
        let felt = decimalText(hardest(judged))
        let load = loadText(judged.load)
        return judged.result(
            judged.load, .hold, "Hit \(judged.hit) at RPE \(felt). Same \(load) until it's RPE \(decimalText(top)).")
    }

    /// Inside the range: more reps, unless trusted ratings say the load is two or more points too hard.
    static func onInRange(_ judged: Judged) -> NextTargetResult {
        if let lighter = tooHard(judged) { return dropping(judged, lighter) }
        let goal = judged.input.prescription.reps.map { " Aim for \(decimalText($0.max)) on every set." } ?? ""
        return judged.result(judged.load, .addReps, "Hit \(judged.hit).\(goal)")
    }
}
