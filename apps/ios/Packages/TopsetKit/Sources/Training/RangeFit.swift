// The opening load when a lift comes back at another rep range, ported from
// packages/training/src/progression/rangeFit.ts: a new program, a changed
// plan, or heavy and light days of the same lift. Shared fixture:
// range-fit.json.

public enum RangeFit {
    /// How far past the range, in reps, the load may land before it is worked out again.
    static let toleranceReps = 0.5

    /// Today's rep range and the top of its RPE.
    public struct Target: Hashable, Sendable {
        public var reps: Bounds
        public var rpeMax: Double

        public init(reps: Bounds, rpeMax: Double) {
            self.reps = reps
            self.rpeMax = rpeMax
        }
    }

    public struct Fit: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// The reps to aim for at that load, always inside the range.
        public var reps: Int
        /// House voice, at most 80 characters.
        public var because: String
    }

    /// A working set with a weight and reps to read.
    struct Lifted {
        var loadLb: Double
        var reps: Int
        var rir: Double
    }

    /// A set's e1RM. High reps overstate strength, so past 12 to failure they
    /// count only when today's reps are as high.
    private static func strength(_ set: Lifted, aimToFailure: Double) -> Double {
        let over = max(0, Double(set.reps) + set.rir - max(E1RM.maxRepsToFailure, aimToFailure))
        return E1RM.epley(loadLb: set.loadLb, reps: set.reps - Int(over.rounded(.up)), rir: set.rir)
    }

    /// The set that shows the most strength, and its e1RM; nil with none to read.
    static func bestSet(_ last: [SetInput], aimToFailure: Double) -> (set: Lifted, e1rmLb: Double)? {
        let sets = last.compactMap { set -> Lifted? in
            guard set.type != .warmup, !set.type.isPart, let load = set.loadLb, load > 0, let reps = set.reps, reps > 0
            else { return nil }
            return Lifted(loadLb: load, reps: reps, rir: set.rpe.map { 10 - $0 } ?? 0)
        }
        guard var best = sets.first else { return nil }
        var e1rm = strength(best, aimToFailure: aimToFailure)
        for set in sets.dropFirst() {
            let next = strength(set, aimToFailure: aimToFailure)
            if next > e1rm { (best, e1rm) = (set, next) }
        }
        return (best, e1rm)
    }

    /// The load for the aim: lighter unless that is a big kit step, heavier rounded down.
    private static func load(from: Double, aim: Double, kit: InSession.Kit) -> Double {
        aim < from
            ? Loads.lighter(from, by: 1 - aim / from, loadingType: kit.loadingType, gym: kit.gym) ?? from
            : max(from, Loads.snap(aim, loadingType: kit.loadingType, gym: kit.gym, mode: .down))
    }

    /// The load and reps that fit today's range, or nil when the load already
    /// does: at the top of the RPE range it lands within half a rep of the
    /// range. Else it aims for the middle of the range from last time's best
    /// set, and the reps are what that set predicts there, kept inside the
    /// range. Only for lifts loaded in pounds: never bodyweight, holds or
    /// assisted lifts.
    public static func fit(_ loadLb: Double, last: [SetInput], target: Target, kit: InSession.Kit) -> Fit? {
        guard !kit.assisted, kit.loadingType != .bodyweight, kit.loadingType != .time, loadLb > 0 else { return nil }
        let low = Int(target.reps.min)
        let high = Int(target.reps.max)
        let rir = 10 - target.rpeMax
        let middle = (low + high + 1) / 2
        guard let (best, e1rm) = bestSet(last, aimToFailure: Double(middle) + rir) else { return nil }
        func reps(at load: Double) -> Double { (30 * e1rm) / load - 30 - rir }
        let now = reps(at: loadLb)
        guard now < target.reps.min - toleranceReps || now > target.reps.max + toleranceReps else { return nil }
        let fitted = load(from: loadLb, aim: E1RM.loadForReps(e1rmLb: e1rm, reps: middle, rir: rir), kit: kit)
        let range = low == high ? "\(low)" : "\(low)\u{2013}\(high)"
        return Fit(
            loadLb: fitted, reps: min(high, max(low, Int(reps(at: fitted).rounded(.down)))),
            because: clip("Set for \(range) reps, from your \(loadText(best.loadLb)) × \(best.reps) last time."))
    }
}
