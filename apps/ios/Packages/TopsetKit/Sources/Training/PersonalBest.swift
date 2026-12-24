/// A new best on one exercise, found when a workout finishes.
public struct PersonalBest: Hashable, Sendable {
    public var e1rmLb: Double
    /// The set it came from: "185 × 8 @ 8".
    public var fromSet: String

    public init(e1rmLb: Double, fromSet: String) {
        self.e1rmLb = e1rmLb
        self.fromSet = fromSet
    }

    /// A best when this workout's top e1RM beats every earlier one. The first
    /// time an exercise is logged sets the bar but is not called a best.
    public static func find(
        sets: [SetInput],
        traits: ExerciseTraits,
        previousBestLb: Double?,
        bodyweightLb: Double? = nil
    ) -> PersonalBest? {
        let best = E1RM.best(
            sets,
            tracking: traits.tracking,
            loadingType: traits.loadingType,
            bodyweightLb: bodyweightLb
        )
        guard let best, let previousBestLb, best.e1rmLb > previousBestLb else { return nil }
        return PersonalBest(e1rmLb: best.e1rmLb, fromSet: setText(sets[best.setIndex]))
    }

    /// "185 × 8 @ 8", the house way to write a set; "185 × 8, 2 left" in a lifter's first year.
    public static func setText(_ set: SetInput) -> String {
        let load = set.loadLb.map { loadText($0) } ?? "BW"
        let reps = set.reps.map(String.init) ?? "–"
        let rpe = set.rpe.map(EffortScale.current.after) ?? ""
        return "\(load) × \(reps)\(rpe)"
    }
}
