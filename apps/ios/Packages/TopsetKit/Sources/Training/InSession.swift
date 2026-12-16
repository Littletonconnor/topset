// Moves within one session while a lift finds its weight, ported from
// packages/training/src/progression/inSession.ts: a working set far off its
// target moves the next one. Warm-ups are never rated, so the first working
// set is the first signal. Shared fixture: in-session.json.

public enum InSession {
    static let perPoint = 0.04
    static let maxSetRaise = 0.1
    static let maxSetDrop = 0.15
    static let maxAdjustments = 2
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
        /// Changes already made to this exercise today.
        public var adjustments: Int
        /// A set landed within a point of target, which ends the changes.
        public var settled: Bool
        /// Whole reps the lifter's ratings run easy (+) or hard (−), from `RatingOffset.applied`.
        public var ratingOffset: Double

        public init(loadLb: Double, first: Bool, adjustments: Int, settled: Bool, ratingOffset: Double = 0) {
            self.loadLb = loadLb
            self.first = first
            self.adjustments = adjustments
            self.settled = settled
            self.ratingOffset = ratingOffset
        }
    }

    private static func snapDown(_ load: Double, _ loadingType: LoadingType, _ gym: GymInput) -> Double {
        Loads.snap(load, loadingType: loadingType, gym: gym, mode: .down)
    }

    /// The next working set's load. Two or more points off target (each rep
    /// short of the range, or past its top, is a point, and reps past the top
    /// offset RPE over target) moves it 4% a point, at most 10% up and
    /// 15% down; a first set 3 or more reps short, or at RPE 10 short of the
    /// range, drops the full 15%. One point off is noise and holds. Two
    /// changes at most. RPE 6 at the top of the range is open-ended (4 or more
    /// left), so it counts a point further under. Ratings are read through the
    /// lifter's rating offset. On an assisted lift the load is the help, so it moves
    /// the other way: lighter is more help.
    public static func nextSetLoad(
        after set: Logged,
        target: (reps: Bounds, rpe: Bounds),
        progress: Progress,
        kit: Kit
    ) -> Load {
        let assisted = kit.assisted
        let loadLb = progress.loadLb
        let hold = Load(loadLb: loadLb, because: nil)
        guard !progress.settled, progress.adjustments < maxAdjustments else { return hold }
        let short = max(0, Int(target.reps.min) - set.reps)
        let extra = max(0, set.reps - Int(target.reps.max))
        let read = Logged(
            reps: set.reps, rpe: set.rpe.map { RatingOffset.corrected($0, applied: progress.ratingOffset) })
        let change = changeFor(read, target: target, first: progress.first)
        let load = change == 0 ? loadLb : moved(loadLb, change: change, kit: kit)
        let wrongWay = assisted ? (change > 0) == (load > loadLb) : change > 0 && load < loadLb
        guard load != loadLb, !wrongWay else { return hold }
        return Load(
            loadLb: load,
            because: clip(
                "\(said(set, target: target, short: short, extra: extra)) \(nextText(from: loadLb, to: load, assisted: assisted))"
            ))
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

    /// The share to move the next set by: negative is lighter, 0 holds.
    private static func changeFor(_ set: Logged, target: (reps: Bounds, rpe: Bounds), first: Bool) -> Double {
        let short = Double(max(0, Int(target.reps.min) - set.reps))
        let over = set.rpe.map { max(0, $0 - target.rpe.max) } ?? 0
        let extra = Double(max(0, set.reps - Int(target.reps.max)))
        let lighter =
            short > 0 ? 0 : (set.rpe.map { max(0, target.rpe.min - $0 + openEnded(set, target: target)) } ?? 0) + extra
        if first, short >= 3 || (short > 0 && set.rpe == 10) { return -maxSetDrop }
        // Reps past the top offset effort over target, and effort over target
        // offsets them: 13 reps at RPE 10 against 8–10 @ 8 is one point light.
        let down = max(0, over + short - extra)
        let up = max(0, lighter - over)
        if down >= 2 { return -min(perPoint * down, maxSetDrop) }
        return up >= 2 ? min(perPoint * up, maxSetRaise) : 0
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
