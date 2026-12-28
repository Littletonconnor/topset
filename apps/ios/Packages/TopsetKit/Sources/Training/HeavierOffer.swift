/// Going heavier after a set that beat its reps: an offer, never a change the
/// app makes. Read from reps, since many lifters never rate a set. The rule
/// follows autoregulated progressive resistance exercise (APRE), which adds 5
/// to 10 lb when a set of 3 goes to 5 or 6 reps.
public enum HeavierOffer {
    /// Load added for each rep past the top. A rep is worth about 3%, so some
    /// of the room is kept for the fatigue of the sets still to come.
    static let perRep = 0.02
    static let maxRaise = 0.05
    /// Extra reps before a set reads as light, and the share of a longer set that takes:
    /// two reps past 5 say more than two past 20.
    static let minExtra = 2.0
    static let extraShare = 0.2
    static let maxChanges = 2

    public struct Next: Hashable, Sendable {
        public var loadLb: Double
        /// The most reps to aim for there, inside the range: a big step on dumbbells takes some off.
        public var reps: Int
        /// Reps the set went past its target.
        public var extra: Int
    }

    /// The set just done and what it aimed for.
    public struct Done: Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int
        /// Read through the lifter's rating offset; nil when not rated.
        public var rpe: Double?
        public var target: Bounds
        public var hardest: Double
        /// Times the lift's load already changed today.
        public var changes: Int

        public init(loadLb: Double, reps: Int, rpe: Double?, target: Bounds, hardest: Double, changes: Int) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
            self.target = target
            self.hardest = hardest
            self.changes = changes
        }
    }

    /// The heavier load worth offering: 2% a rep past the top, at most 5%,
    /// rounded down to the gym. When the gym's next load up is a bigger step,
    /// that one, as long as the set just done says the lifter still gets the
    /// reps. Never past `ceilingLb`. Nil when the set wasn't light, was rated
    /// harder than its target, or no such load exists.
    public static func next(after set: Done, ceilingLb: Double? = nil, kit: InSession.Kit) -> Next? {
        let extra = Double(set.reps) - set.target.max
        let needed = max(minExtra, roundHalfUp(set.target.max * extraShare))
        guard extra >= needed, set.rpe ?? 0 <= set.hardest, set.changes < maxChanges, set.loadLb > 0,
            !kit.assisted, kit.loadingType != .time, kit.loadingType != .bodyweight
        else { return nil }
        let ceiling = ceilingLb ?? .infinity
        let raised = min(set.loadLb * (1 + min(perRep * extra, maxRaise)), ceiling)
        let share = Loads.snap(raised, loadingType: kit.loadingType, gym: kit.gym, mode: .down)
        let load =
            share > set.loadLb
            ? share : Loads.snap(set.loadLb + 0.01, loadingType: kit.loadingType, gym: kit.gym, mode: .up)
        let reps = min(set.target.max, repsLeft(at: load, after: set))
        guard load > set.loadLb, load <= ceiling + 0.01, reps >= set.target.min else { return nil }
        return Next(loadLb: load, reps: Int(reps), extra: Int(extra))
    }

    /// Whole reps the same effort gets at another load, by Epley's formula.
    private static func repsLeft(at load: Double, after set: Done) -> Double {
        (30 * (set.loadLb * (1 + Double(set.reps) / 30) / load - 1) + 1e-9).rounded(.down)
    }
}
