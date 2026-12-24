// Moves within one session, ported from
// packages/training/src/progression/inSession.ts: a working set harder than
// its target eases the sets still to come, on every lift, and one far under
// it makes them heavier while the lift finds its weight. Warm-ups are never
// rated, so the first working set is the first signal. Shared fixture:
// in-session.json.

public enum InSession {
    static let perPoint = 0.04
    static let maxSetRaise = 0.1
    static let maxSetDrop = 0.15
    static let maxAdjustments = 2
    /// Points under target before a set reads as light: one is noise. One point over is enough to ease.
    static let lightPoints = 2.0
    /// A lighter load further off than this, and than twice the share asked for, waits: reps come off first.
    static let maxCloseDrop = 0.1
    static let openEndedRpe = 6.0

    public struct Load: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// House voice, at most 80 characters; nil when the load stays.
        public var because: String?

        public init(loadLb: Double, because: String?) {
            self.loadLb = loadLb
            self.because = because
        }
    }

    /// The next working set: its load, or the same load for fewer reps.
    public struct Next: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// Fewer reps to aim for, when the set was too hard and the kit has
        /// no lighter load close enough; else nil.
        public var reps: Int?
        /// House voice, at most 80 characters; nil when the set stays as planned.
        public var because: String?

        public init(loadLb: Double, reps: Int? = nil, because: String?) {
            self.loadLb = loadLb
            self.reps = reps
            self.because = because
        }
    }

    /// What a load is snapped to: the kit, the gym, and whether the load is
    /// an assisted lift's help (lighter is then more help).
    public struct Kit: Hashable, Sendable {
        public var loadingType: LoadingType
        public var gym: GymInput
        public var assisted: Bool

        public init(_ loadingType: LoadingType, _ gym: GymInput, assisted: Bool = false) {
            self.loadingType = loadingType
            self.gym = gym
            self.assisted = assisted
        }
    }

    /// One working set as logged.
    public struct Logged: Codable, Hashable, Sendable {
        public var reps: Int
        public var rpe: Double?

        public init(reps: Int, rpe: Double?) {
            self.reps = reps
            self.rpe = rpe
        }
    }

    /// A set with its load, as logged: the first working set.
    public struct Rated: Codable, Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int
        public var rpe: Double?

        public init(loadLb: Double, reps: Int, rpe: Double?) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
        }
    }

    /// Where the next set stands: the load just lifted and today's changes so far.
    public struct Progress: Hashable, Sendable {
        public var loadLb: Double
        /// True for the exercise's first working set today.
        public var first: Bool
        /// Whether Topset is still learning the lift. Only then does a light set make the next one heavier.
        public var learning: Bool
        /// Changes already made to this exercise today. Two end the raises.
        public var adjustments: Int
        /// A set landed within a point of target, which ends the raises.
        public var settled: Bool
        /// Whole reps the lifter's ratings run easy (+) or hard (−), from `RatingOffset.applied`.
        public var ratingOffset: Double

        public init(
            loadLb: Double, first: Bool, learning: Bool, adjustments: Int, settled: Bool, ratingOffset: Double = 0
        ) {
            self.loadLb = loadLb
            self.first = first
            self.learning = learning
            self.adjustments = adjustments
            self.settled = settled
            self.ratingOffset = ratingOffset
        }
    }

    private static func snapDown(_ load: Double, _ loadingType: LoadingType, _ gym: GymInput) -> Double {
        Loads.snap(load, loadingType: loadingType, gym: gym, mode: .down)
    }

    /// The next working set. Each rep short of the range, or past its top, is
    /// a point, and reps past the top offset RPE over target. One point too
    /// hard or more eases the load 4% a point, at most 15%, whatever the sets
    /// before it did: sets only get harder from there. A first set 3 or more
    /// reps short, or at RPE 10 short of the range, drops the full 15%. When
    /// the next load down is a far bigger step (40 to 35 lb dumbbells for 4%),
    /// or the lift has no load, reps inside the range come off first. Two or
    /// more points too easy raises the load 4% a point, at most 10%, only
    /// while Topset is learning the lift, at most twice and not once a set
    /// landed. RPE 6 at the top of the range is open-ended (4 or more left),
    /// so it counts a point further under. Ratings are read through the
    /// lifter's rating offset. On an assisted lift the load is the help, so it
    /// moves the other way: lighter is more help.
    public static func nextSetLoad(
        after set: Logged,
        target: (reps: Bounds, rpe: Bounds),
        progress: Progress,
        kit: Kit
    ) -> Next {
        let loadLb = progress.loadLb
        let hold = Next(loadLb: loadLb, because: nil)
        let read = Logged(
            reps: set.reps, rpe: set.rpe.map { RatingOffset.corrected($0, applied: progress.ratingOffset) })
        let off = points(read, target: target)
        // A first set at RPE 10 short of the range drops the most, by the rating as logged.
        let change = changeFor(off, failed: progress.first && off.short > 0 && set.rpe == 10, progress: progress)
        let load = change == 0 ? loadLb : moved(loadLb, change: change, kit: kit)
        let said = said(set, target: target, short: Int(off.short), extra: Int(off.extra))
        if change < 0, !closeEnough(from: loadLb, to: load, change: change),
            let reps = fewerReps(than: set.reps, down: off.down, target: target.reps)
        {
            return Next(loadLb: loadLb, reps: reps, because: clip("\(said) Next set, aim for \(reps)."))
        }
        let wrongWay = kit.assisted ? (change > 0) == (load > loadLb) : change > 0 && load < loadLb
        guard load != loadLb, !wrongWay else { return hold }
        return Next(
            loadLb: load, because: clip("\(said) \(nextText(from: loadLb, to: load, assisted: kit.assisted))"))
    }

    /// Whether the kit's next load down is about the drop asked for: within 10%, or twice the share.
    private static func closeEnough(from: Double, to load: Double, change: Double) -> Bool {
        load != from && abs(load - from) <= from * max(maxCloseDrop, -2 * change) + 1e-9
    }

    /// The other way to ease: a rep off per point over target and one more
    /// for the fatigue still to come, never under the range. Nil when there
    /// are none to take.
    private static func fewerReps(than done: Int, down: Double, target: Bounds) -> Int? {
        let eased = min(done, Int(target.max)) - Int(down.rounded(.up)) - 1
        let reps = max(Int(target.min), eased)
        return reps < done ? reps : nil
    }

    /// The load after a change: a share more or less (never a big kit step
    /// down), or on an assisted lift that share less or more help.
    private static func moved(
        _ loadLb: Double, change: Double, kit: Kit
    ) -> Double {
        if !kit.assisted, change < 0 {
            return Loads.lighter(loadLb, by: -change, loadingType: kit.loadingType, gym: kit.gym) ?? loadLb
        }
        guard kit.assisted else { return snapDown(loadLb * (1 + change), kit.loadingType, kit.gym) }
        return Loads.snap(
            loadLb * (1 - change), loadingType: kit.loadingType, gym: kit.gym, mode: change < 0 ? .up : .down)
    }

    /// "Next set 185.", or on an assisted lift "Assist up to 60."
    private static func nextText(from: Double, to load: Double, assisted: Bool) -> String {
        guard assisted else { return "Next set \(loadText(load))." }
        return load > from ? "Assist up to \(loadText(load))." : "Assist down to \(loadText(load))."
    }
}

extension InSession {
    /// How far a set landed from its target, in points.
    private struct Points {
        let down: Double
        let up: Double
        let short: Double
        let extra: Double
    }

    private static func points(_ set: Logged, target: (reps: Bounds, rpe: Bounds)) -> Points {
        let short = Double(max(0, Int(target.reps.min) - set.reps))
        let extra = Double(max(0, set.reps - Int(target.reps.max)))
        let over = set.rpe.map { max(0, $0 - target.rpe.max) } ?? 0
        let under =
            short > 0 ? 0 : set.rpe.map { max(0, target.rpe.min - $0 + openEnded(set, target: target)) } ?? 0
        // Reps past the top offset effort over target, and effort over target
        // offsets them: 13 reps at RPE 10 against 8–10 @ 8 is one point light.
        return Points(
            down: max(0, over + short - extra), up: max(0, under + extra - over), short: short, extra: extra)
    }

    /// The share to move the next set by: negative is lighter, 0 holds.
    private static func changeFor(_ off: Points, failed: Bool, progress: Progress) -> Double {
        if failed || (progress.first && off.short >= 3) { return -maxSetDrop }
        if off.down > 0 { return -min(perPoint * off.down, maxSetDrop) }
        let mayRaise = progress.learning && !progress.settled && progress.adjustments < maxAdjustments
        return off.up >= lightPoints && mayRaise ? min(perPoint * off.up, maxSetRaise) : 0
    }

    /// RPE 6 means 4 or more reps left, so it may be far more: at the top of
    /// the range it reads one point easier.
    public static func openEnded(_ set: Logged, target: (reps: Bounds, rpe: Bounds)) -> Double {
        guard let rpe = set.rpe, rpe <= openEndedRpe, Double(set.reps) >= target.reps.max else { return 0 }
        return 1
    }

    private static func said(_ set: Logged, target: (reps: Bounds, rpe: Bounds), short: Int, extra: Int) -> String {
        let minimum = decimalText(target.reps.min)
        if short > 0 {
            guard let rpe = set.rpe else { return "\(set.reps) of \(minimum)." }
            return "\(set.reps) of \(minimum) at RPE \(decimalText(rpe))."
        }
        if extra > 0 {
            guard let rpe = set.rpe else { return "\(set.reps) reps." }
            return "\(set.reps) reps at RPE \(decimalText(rpe))."
        }
        return "That was RPE \(decimalText(set.rpe ?? 0))."
    }
}
