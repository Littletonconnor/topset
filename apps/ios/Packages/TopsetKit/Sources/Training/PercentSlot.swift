// A lift written as a percent of the lifter's max, ported from
// packages/training/src/percentWave.ts: the plan names the heaviest week, the
// last one before a deload. Each week before it is 5 points lighter with a
// rep more, and the deload week is 20 points lighter, so 85% for 3 runs 75,
// 80, 85 and then 65. Shared fixture: block-ramp.json.

public struct PercentSlot: Codable, Hashable, Sendable {
    public var pct: Double
    public var reps: Bounds?
    /// The last set goes past its reps while there are some left.
    public var amrapLast: Bool

    public init(pct: Double, reps: Bounds?, amrapLast: Bool) {
        self.pct = pct
        self.reps = reps
        self.amrapLast = amrapLast
    }

    /// Points lighter for each week before the heaviest, and how many weeks that goes on for.
    static let step = 5.0
    static let mostSteps = 3
    /// The deload week: this much under the heaviest, at the reps of the week that starts a run of three.
    static let light = 20.0
    static let lightReps = 2
    /// The least a program can ask for, as the schema allows.
    static let least = 40.0

    /// The slot as the week runs it.
    public func week(_ at: BlockRamp.Week) -> PercentSlot {
        guard let run = BlockRamp.run(of: at) else {
            return at.deloads.contains(at.week) ? lighter(by: Self.light, moreReps: Self.lightReps) : self
        }
        let back = Swift.min(Self.mostSteps, run.length - 1 - run.index)
        return back == 0 ? self : lighter(by: Double(back) * Self.step, moreReps: back)
    }

    private func lighter(by points: Double, moreReps: Int) -> PercentSlot {
        PercentSlot(
            pct: Swift.max(Swift.min(Self.least, pct), pct - points),
            reps: reps.map { Bounds(min: $0.min + Double(moreReps), max: $0.max + Double(moreReps)) },
            amrapLast: false)
    }
}
