/// The first sets of a lift, one step heavier than the rest while the lift moves up one set at a time.
public struct FirstSets: Codable, Hashable, Sendable {
    /// How many sets, from set 1.
    public var sets: Int
    public var loadLb: Double
    public var reps: Bounds

    public init(sets: Int, loadLb: Double, reps: Bounds) {
        self.sets = sets
        self.loadLb = loadLb
        self.reps = reps
    }

    /// The reps a set aims for at a load a big step above the rest of its lift's, or nil when it is no such step.
    public static func reps(at loadLb: Double, from planned: Double, range: Bounds) -> Bounds? {
        DoubleProgression.isBig(planned, loadLb) ? DoubleProgression.startingReps(range) : nil
    }
}

/// How a lift's sets differ next time, while it climbs one set at a time.
public struct Climb: Hashable, Sendable {
    /// The first sets, when they go a step heavier than the rest.
    public var firstSets: FirstSets?
    /// The set that aims for one more rep, counted from 0.
    public var oneMore: Int?

    public init(firstSets: FirstSets? = nil, oneMore: Int? = nil) {
        self.firstSets = firstSets
        self.oneMore = oneMore
    }
}
