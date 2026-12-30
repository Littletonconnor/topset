// The steps of a weight stack, ported from packages/training/src/liftGym.ts. Fixture: lift-gym.json.

/// A stack's plates: `stepLb` apart, the lightest at `baseLb` or, when that is 0, at the first step.
public struct WeightStack: Codable, Hashable, Sendable {
    public var stepLb: Double
    public var baseLb: Double

    public init(stepLb: Double, baseLb: Double) {
        self.stepLb = stepLb
        self.baseLb = baseLb
    }

    /// Sessions of a lift its stack is read from, the most recent first.
    private static let sessions = 15
    /// Different weights, and the sessions they come from, before a stack's steps are known.
    private static let fewestLoads = 4
    private static let fewestSessions = 3
    /// A stack never steps further than this many of the gym's own steps: 20 lb.
    private static let mostSteps = 4.0

    /// The steps of a stack, from the working loads of its last sessions,
    /// most recent first: 4 weights that all sit 10 lb apart mean a stack with
    /// no 5 lb steps. Nil until there is enough to go on, and as soon as one
    /// set is off the steps, when the gym's own step stands.
    public static func read(_ sessions: [[Double]], gym: GymInput) -> WeightStack? {
        let recent = sessions.prefix(Self.sessions).map { $0.filter { $0 > 0 } }.filter { !$0.isEmpty }
        let quarter = gym.quarterLb
        let quarters = Set(recent.joined().map { roundHalfUp($0 / quarter * 1000) / 1000 })
        let loads = quarters.compactMap { Int(exactly: $0) }.sorted()
        guard let lightest = loads.first, loads.count == quarters.count, loads.count >= fewestLoads,
            recent.count >= fewestSessions
        else { return nil }
        let step = loads.reduce(0) { divisor($0, $1 - lightest) }
        let own = gym.machineStepLb / quarter
        guard Double(step) > own + 1e-6, Double(step) <= own * mostSteps + 1e-6 else { return nil }
        return WeightStack(stepLb: Double(step) * quarter, baseLb: Double(lightest % step) * quarter)
    }

    /// The largest whole number that goes into both.
    private static func divisor(_ first: Int, _ second: Int) -> Int {
        second == 0 ? first : divisor(second, first % second)
    }
}
