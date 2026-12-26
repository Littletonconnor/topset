// What the one-set-at-a-time rules share, ported from packages/training/src/progression/bigStep.ts: when a lift's next
// load is a big step, what a set on it aims for, and the words for the sets that take it.

extension DoubleProgression {
    /// Reps under where a set may start on the new load at which it goes back down.
    private static let tooFewReps = 2

    /// Whether the next load is a big step up. On an assisted lift any less help is worth taking a set at a time.
    static func isBig(_ from: Double, _ to: Double, assisted: Bool = false) -> Bool {
        from > 0 && (assisted ? to < from : (to - from) / from > bigStep)
    }

    /// The rep range of a lift that can move one set at a time: several sets, of a load not added to the body. Else nil.
    static func turnReps(_ judged: Judged) -> Bounds? {
        let input = judged.input
        guard input.prescription.scheme != .topBackoff, !input.linear, input.loadingType != .bodyweight,
            judged.sets.count > 1
        else { return nil }
        return input.prescription.reps
    }

    /// What a set on the new load aims for, from just over half the bottom of the range: 5 to 8 when the range is
    /// 8 to 12.
    static func startingReps(_ reps: Bounds) -> Bounds {
        Bounds(min: (reps.min / 2).rounded(.down) + 1, max: reps.min)
    }

    /// Whether sets on a new load fell so far short that every set goes back down.
    static func tooFew(_ got: [Int], _ reps: Bounds) -> Bool {
        Double(got.max() ?? 0) < startingReps(reps).min - Double(tooFewReps)
    }

    static func repsOf(_ sets: some Sequence<SetInput>) -> [Int] {
        sets.map { $0.reps ?? 0 }
    }

    /// "Set 1", "Sets 1 and 2", "Sets 1 to 3".
    static func firstText(_ count: Int) -> String {
        switch count {
        case 1: "Set 1"
        case 2: "Sets 1 and 2"
        default: "Sets 1 to \(count)"
        }
    }

    /// A workout with its first `count` sets at `up` and the others at `load`.
    struct Split {
        var count: Int
        let load: Double
        let up: Double
    }

    static func turn(
        _ judged: Judged, _ reps: Bounds, _ split: Split, _ said: (decision: NextTargetResult.Decision, because: String)
    ) -> NextTargetResult {
        var next = judged.result(split.load, said.decision, said.because)
        next.firstSets = FirstSets(sets: split.count, loadLb: split.up, reps: startingReps(reps))
        return next
    }

    /// "Hit 15, 15, 15. Set 1 goes to 20 lb, the rest stay at 15." On an assisted lift, set 1 takes less help.
    static func firstGoes(_ judged: Judged, _ reps: Bounds, _ up: Double) -> NextTargetResult {
        let goes = judged.input.isAssisted ? "takes \(loadLabel(up)) of help" : "goes to \(loadLabel(up))"
        let because = "Hit \(judged.hit). Set 1 \(goes), the rest stay at \(loadText(judged.load))."
        return turn(judged, reps, Split(count: 1, load: judged.load, up: up), (.addLoad, because))
    }
}
