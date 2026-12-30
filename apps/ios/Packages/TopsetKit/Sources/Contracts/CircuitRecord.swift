/// A HIIT workout's rests, the same on each of its moves: `Circuit` in packages/schema/src/log.ts.
public struct CircuitRecord: Codable, Hashable, Sendable {
    /// Between one move and the next, in seconds.
    public var moveRestS: Int
    /// After each round, in seconds.
    public var roundRestS: Int

    public init(moveRestS: Int, roundRestS: Int) {
        self.moveRestS = moveRestS
        self.roundRestS = roundRestS
    }

    enum CodingKeys: String, CodingKey {
        case moveRestS = "move_rest_s"
        case roundRestS = "round_rest_s"
    }
}
