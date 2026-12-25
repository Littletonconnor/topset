/// How much of a lift was still there on the first workout back: today's top
/// set beside the one before the break. Left out when too much of it is gone
/// to be good news, and on an assisted lift, whose weight is help.
public struct KeptAfterBreak: Hashable, Sendable {
    /// The least of the old set's strength worth showing.
    static let least = 0.8
    /// Lifts named on the page.
    static let shown = 2

    public let exerciseID: String
    public let name: String
    public let top: SetInput
    /// Pounds against the set before the break: below 0 for lighter.
    public let loadChange: Double
    public let repsChange: Int
    private let share: Double

    public init?(exerciseID: String, name: String, today: [SetInput], last: [SetInput], assisted: Bool = false) {
        guard !assisted, let now = VersusLastTime.top(of: today), let before = VersusLastTime.top(of: last),
            let nowReps = now.reps, let beforeReps = before.reps
        else { return nil }
        let was = Self.strength(before.loadLb ?? 0, beforeReps)
        guard was > 0 else { return nil }
        share = Self.strength(now.loadLb ?? 0, nowReps) / was
        guard share >= Self.least else { return nil }
        self.exerciseID = exerciseID
        self.name = name
        top = now
        loadChange = (now.loadLb ?? 0) - (before.loadLb ?? 0)
        repsChange = nowReps - beforeReps
    }

    /// The usual rep estimate, or the reps alone without a weight.
    private static func strength(_ load: Double, _ reps: Int) -> Double {
        load > 0 ? load * (1 + Double(reps) / 30) : Double(reps)
    }

    /// The lifts that kept the most, best first.
    public static func best(_ lifts: [KeptAfterBreak]) -> [KeptAfterBreak] {
        Array(lifts.sorted { $0.share > $1.share }.prefix(shown))
    }
}
