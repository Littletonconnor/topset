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

    /// After a workout with its first sets heavier: the next set follows, they stay, or they come back down. Nil when
    /// it wasn't one: `planned`, the load the lift was set to, was the heavier load and the later sets were eased.
    static func onSplit(_ judged: Judged, planned: Double?) -> NextTargetResult? {
        guard let reps = turnReps(judged), let split = splitOf(judged), split.up != planned else { return nil }
        let got = repsOf(judged.sets.prefix(split.count))
        let at = judged.input.isAssisted ? "with \(loadLabel(split.up)) of help" : "at \(loadLabel(split.up))"
        let said = "\(firstText(split.count)) got \(repList(got)) \(at)."
        if tooFew(got, reps) {
            return judged.result(
                split.load, .drop, "\(said) Back to \(loadText(split.load)) on every set to build reps.")
        }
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

    /// The load the lift was set to before `history[0]`: as recorded, else what the sessions before it asked for.
    static func plannedBefore(_ input: NextTargetInput, _ sets: [SetInput]) -> Double? {
        let earlier = input.history.dropFirst().filter { !$0.deload }
        let mixed = sets.contains { $0.loadLb != sets.first?.loadLb }
        guard input.currentLoadLb == nil, mixed, let before = earlier.first else { return input.currentLoadLb }
        guard !judgedSets(before, scheme: input.prescription.scheme).isEmpty else { return nil }
        var then = input
        then.history = Array(earlier)
        return next(then, last: before).loadLb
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
