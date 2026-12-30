import Foundation

/// A HIIT workout before it starts: its moves in order, how many rounds of them, and the two rests.
public struct HIITPlan: Hashable, Sendable {
    public static let usualRounds = 3
    public static let usualMoveRest = 15
    public static let usualRoundRest = 60

    public var moves: [HIITMove]
    public var rounds: Int
    /// Between one move and the next, in seconds.
    public var moveRest: Int
    /// After each round, in seconds.
    public var roundRest: Int

    public init(
        moves: [HIITMove] = [], rounds: Int = usualRounds, moveRest: Int = usualMoveRest,
        roundRest: Int = usualRoundRest
    ) {
        self.moves = moves
        self.rounds = rounds
        self.moveRest = moveRest
        self.roundRest = roundRest
    }

    /// How long it takes, rests included, to the nearest minute and never under one.
    public var minutes: Int {
        let work = moves.reduce(0) { $0 + $1.workSeconds } + max(0, moves.count - 1) * moveRest
        let seconds = work * rounds + max(0, rounds - 1) * roundRest
        return max(1, Int((Double(seconds) / 60).rounded()))
    }

    /// Adds the move, or puts it back in its place when it was there already.
    public mutating func put(_ move: HIITMove) {
        if let index = moves.firstIndex(where: { $0.id == move.id }) {
            moves[index] = move
        } else {
            moves.append(move)
        }
    }
}
