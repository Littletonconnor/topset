// Moves within one session while a lift finds its weight, ported from
// packages/training/src/progression/inSession.ts: the rated last warm-up
// raises a first working load that was set too light, and a working set far
// off its target moves the next one. Shared fixture: in-session.json.

public enum InSession {
    static let perPoint = 0.04
    static let maxWarmupRaise = 0.2
    static let maxSetRaise = 0.1
    static let maxSetDrop = 0.15
    static let maxAdjustments = 2

    public struct Load: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// House voice, at most 80 characters; nil when the load stays.
        public var because: String?

        public init(loadLb: Double, because: String?) {
            self.loadLb = loadLb
            self.because = because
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

    /// A set with its load, as logged: a rated warm-up.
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

        public init(loadLb: Double, first: Bool, adjustments: Int, settled: Bool) {
            self.loadLb = loadLb
            self.first = first
            self.adjustments = adjustments
            self.settled = settled
        }
    }

    private static func snapDown(_ load: Double, _ loadingType: LoadingType, _ gym: GymInput) -> Double {
        Loads.snap(load, loadingType: loadingType, gym: gym, mode: .down)
    }

    /// The first working load after the last warm-up is rated: RPE 5 or
    /// easier means the planned load is too light, so it rises 4% per point
    /// below 6, at most 20%, rounded down.
    public static func afterLastWarmup(
        planned: Double,
        warmupRpe: Double?,
        loadingType: LoadingType,
        gym: GymInput = .standard
    ) -> Load {
        guard let rpe = warmupRpe, rpe <= 5 else { return Load(loadLb: planned, because: nil) }
        let raised = snapDown(planned * (1 + min(perPoint * (6 - rpe), maxWarmupRaise)), loadingType, gym)
        guard raised > planned else { return Load(loadLb: planned, because: nil) }
        return Load(
            loadLb: raised, because: clip("Last warm-up was RPE \(decimalText(rpe)). Starting at \(loadText(raised))."))
    }

    /// The next working set's load. Two or more points off target (each rep
    /// short of the range is a point) moves it 4% a point, at most 10% up and
    /// 15% down; a first set 3 or more reps short, or at RPE 10 short of the
    /// range, drops the full 15%. One point off is noise and holds. Two
    /// changes at most.
    public static func nextSetLoad(
        after set: Logged,
        target: (reps: Bounds, rpe: Bounds),
        progress: Progress,
        kit: (loadingType: LoadingType, gym: GymInput)
    ) -> Load {
        let loadLb = progress.loadLb
        let hold = Load(loadLb: loadLb, because: nil)
        guard !progress.settled, progress.adjustments < maxAdjustments else { return hold }
        let short = max(0, Int(target.reps.min) - set.reps)
        let change = changeFor(set, target: target, first: progress.first)
        let load = change == 0 ? loadLb : snapDown(loadLb * (1 + change), kit.loadingType, kit.gym)
        guard load != loadLb, change <= 0 || load > loadLb else { return hold }
        return Load(
            loadLb: load, because: clip("\(said(set, target: target, short: short)) Next set \(loadText(load))."))
    }

    /// The share to move the next set by: negative is lighter, 0 holds.
    private static func changeFor(_ set: Logged, target: (reps: Bounds, rpe: Bounds), first: Bool) -> Double {
        let short = Double(max(0, Int(target.reps.min) - set.reps))
        let over = set.rpe.map { max(0, $0 - target.rpe.max) } ?? 0
        let under = short > 0 ? 0 : (set.rpe.map { max(0, target.rpe.min - $0) } ?? 0)
        if first, short >= 3 || (short > 0 && set.rpe == 10) { return -maxSetDrop }
        let down = over + short
        if down >= 2 { return -min(perPoint * down, maxSetDrop) }
        return under >= 2 ? min(perPoint * under, maxSetRaise) : 0
    }

    private static func said(_ set: Logged, target: (reps: Bounds, rpe: Bounds), short: Int) -> String {
        let minimum = decimalText(target.reps.min)
        if short > 0 {
            guard let rpe = set.rpe else { return "\(set.reps) of \(minimum)." }
            return "\(set.reps) of \(minimum) at RPE \(decimalText(rpe))."
        }
        return "That was RPE \(decimalText(set.rpe ?? 0))."
    }
}
