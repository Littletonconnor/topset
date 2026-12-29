// Small lifts, one set at a time, ported from packages/training/src/progression/oneSetUp.ts. A lateral raise that goes
// from 15 to 20 lb jumps by a third, too much for every set at once. So set 1 goes up as soon as its reps say it can,
// the others stay, and each set follows once the ones before it reach the bottom of the range at the new load.

extension DoubleProgression {
    /// Reps past the top of the range that send set 1 up whatever its rating, and the extra ones for each try that
    /// failed.
    private static let repsFirst = 3
    private static let repsAfterTry = 2
    /// More reps than this say little about a heavier load, so set 1 tries it again.
    private static let mostReps = 25
    /// Workouts in a row at the top of the range, too hard for a step, before set 1 of an assisted lift takes it.
    private static let heldSessions = 3

    /// The reps a set of today's load says the lifter has at `up`, keeping the target's reps in reserve.
    private static func repsAt(_ judged: Judged, _ set: SetInput, _ up: Double) -> Double {
        let reserve = 10 - (judged.input.prescription.rpe?.max ?? 8)
        let left =
            ratedRpe(set).map { 10 - RatingOffset.corrected($0, applied: judged.input.ratingOffset) } ?? reserve
        let toFailure = (30 + Double(set.reps ?? 0) + left) * judged.load / up - 30
        return (toFailure + 1e-9).rounded(.down) - reserve
    }

    /// How many workouts, among those Topset reads, tried `up` and fell far short there.
    private static func failedTries(_ judged: Judged, _ up: Double, _ reps: Bounds) -> Int {
        judged.input.history.count { exposure in
            let sets = exposure.deload ? [] : judgedSets(exposure, scheme: .straight)
            let heavy = repsOf(sets.filter { $0.loadLb == up })
            return !heavy.isEmpty && tooFew(heavy, reps)
        }
    }

    /// "Hit 12, 12, 12. Aim for 15 on set 1 to try 20 lb.", with a word on the dumbbell steps when it fits whole.
    private static func aimText(_ judged: Judged, _ aim: Int, _ up: Double) -> String {
        let goal = "Hit \(judged.hit). Aim for \(aim) on set 1 to try \(loadLabel(up))"
        let huge = judged.input.loadingType == .dumbbell && (up - judged.load) / judged.load > hugeStep
        let hinted = "\(goal), or check your dumbbell steps."
        return huge && clip(hinted) == hinted ? hinted : "\(goal)."
    }

    /// Every set at the top of the range and the next load a big step away: set 1 takes it once its reps say it can,
    /// and until then the reps climb. Nil when the step is small, or the lift moves all its sets together.
    static func firstSetUp(_ judged: Judged, _ up: Double) -> NextTargetResult? {
        guard !judged.input.isAssisted, let reps = turnReps(judged), let first = judged.sets.first,
            isBig(judged.load, up), !judged.sets.allSatisfy({ repsAt(judged, $0, up) >= reps.min })
        else { return nil }
        let tries = failedTries(judged, up, reps)
        let top = Int(reps.max)
        let aim = max(top + 1, min(mostReps, top + repsFirst + repsAfterTry * tries))
        let says = tries == 0 && repsAt(judged, first, up) >= startingReps(reps).min
        if says || (first.reps ?? 0) >= aim { return firstGoes(judged, reps, up) }
        var next = judged.result(judged.load, .addReps, aimText(judged, aim, up))
        next.oneMore = 0
        return next
    }

    /// The first sets one step above the rest: how many, and both loads. Nil for any other workout.
    private static func splitOf(_ judged: Judged) -> Split? {
        let loads = judged.sets.map { $0.loadLb ?? 0 }
        guard let up = loads.first, let load = loads.last, let count = loads.firstIndex(where: { $0 != up }),
            loads[count...].allSatisfy({ $0 == load }), isBig(load, up, assisted: judged.input.isAssisted),
            nextLoadUp(load, judged.input) == up
        else { return nil }
        return Split(count: count, load: load, up: up)
    }

    /// Whether the first sets were rated a point or more under the target: the others can follow at once.
    private static func withRoom(_ judged: Judged, _ count: Int) -> Bool {
        guard let top = judged.input.prescription.rpe?.max else { return false }
        return judged.sets.prefix(count).allSatisfy { (rpeForTarget($0, judged.input) ?? top) < top }
    }

    /// The first sets reached the bottom of the range: the next one follows, or every set does.
    private static func nextFollows(
        _ judged: Judged, _ reps: Bounds, _ split: Split, said: String
    ) -> NextTargetResult {
        if split.count + 1 >= judged.input.prescription.sets || withRoom(judged, split.count) {
            return judged.result(split.up, .addLoad, "\(said) Now every set.")
        }
        var more = split
        more.count += 1
        return turn(judged, reps, more, (.addLoad, "\(said) Set \(more.count) goes up too."))
    }

    /// "at 20 lb", or "with 20 lb of help" on an assisted lift.
    private static func atText(_ judged: Judged, _ up: Double) -> String {
        judged.input.isAssisted ? "with \(loadLabel(up)) of help" : "at \(loadLabel(up))"
    }

    /// "Set 1 got 6 at 20 lb."
    private static func gotText(_ judged: Judged, _ got: [Int], _ up: Double) -> String {
        "\(firstText(got.count)) got \(repList(got)) \(atText(judged, up))."
    }

    /// The first sets fell far short: every set goes back to the load the others held.
    private static func backDown(_ judged: Judged, _ load: Double, _ said: String) -> NextTargetResult {
        judged.result(load, .drop, "\(said) Back to \(loadText(load)) on every set to build reps.")
    }

    /// After a workout that was to have its first sets heavier and stopped before the lighter ones: the same sets
    /// again, never every set at the heavier load. Nil when it wasn't one. `asked` is what the workouts before it
    /// asked for.
    private static func stoppedInTurn(_ judged: Judged, asked: NextTargetResult?) -> NextTargetResult? {
        guard let reps = judged.input.prescription.reps, let first = asked?.firstSets, let load = asked?.loadLb,
            judged.sets.count <= first.sets, judged.load == first.loadLb
        else { return nil }
        let up = first.loadLb
        let got = repsOf(judged.sets)
        if tooFew(got, reps) { return backDown(judged, load, gotText(judged, got, up)) }
        let sets = "\(firstText(first.sets).lowercased()) \(atText(judged, up))"
        let because = "Same again: \(sets), the rest at \(loadText(load))."
        return turn(judged, reps, Split(count: first.sets, load: load, up: up), (.hold, because))
    }

    /// After a workout with its first sets heavier: the next set follows, they stay, or they come back down. Nil when
    /// it wasn't one: `planned`, the load the lift was set to, was the heavier load and the later sets were eased.
    private static func onSplit(_ judged: Judged, planned: Double?) -> NextTargetResult? {
        guard let reps = turnReps(judged), let split = splitOf(judged), split.up != planned else { return nil }
        let got = repsOf(judged.sets.prefix(split.count))
        let said = gotText(judged, got, split.up)
        if tooFew(got, reps) { return backDown(judged, split.load, said) }
        if got.allSatisfy({ Double($0) >= reps.min }) { return nextFollows(judged, reps, split, said: said) }
        let who =
            switch split.count {
            case 1: "it gets"
            case 2: "both get"
            default: "all get"
            }
        let because = "\(said) Set \(split.count + 1) goes up once \(who) \(decimalText(reps.min))."
        return turn(judged, reps, split, (.addReps, because))
    }

    /// What the sessions before `history[0]` asked for, or nil with none to read.
    private static func askedBefore(_ input: NextTargetInput) -> NextTargetResult? {
        let earlier = input.history.dropFirst().filter { !$0.deload }
        guard let before = earlier.first, !judgedSets(before, scheme: input.prescription.scheme).isEmpty else {
            return nil
        }
        var then = input
        then.currentLoadLb = nil
        then.history = Array(earlier)
        return next(then, last: before)
    }

    /// After a workout whose first sets were heavier, or were to be: the next step, or nil when it wasn't one.
    static func oneSetAtATime(_ judged: Judged) -> NextTargetResult? {
        let (input, sets) = (judged.input, judged.sets)
        if sets.contains(where: { $0.loadLb != sets.first?.loadLb }) {
            return onSplit(judged, planned: input.currentLoadLb ?? askedBefore(input)?.loadLb)
        }
        let cutShort = sets.count < input.prescription.sets && input.currentLoadLb != judged.load
        return cutShort ? stoppedInTurn(judged, asked: askedBefore(input)) : nil
    }

    /// Top reps that stay harder than the target, workout after workout, on an assisted lift: set 1 takes less help and
    /// the others keep theirs, so the lift moves without every set getting harder. Nil before the third such workout.
    static func lessHelpFirst(_ judged: Judged) -> NextTargetResult? {
        guard judged.input.isAssisted, let reps = turnReps(judged), let up = nextLoadUp(judged.load, judged.input)
        else { return nil }
        let held = atThisLoad(judged, limit: heldSessions)
        guard held.count == heldSessions, held.allSatisfy({ repsOf($0).allSatisfy { Double($0) >= reps.max } })
        else { return nil }
        return firstGoes(judged, reps, up)
    }
}
