import Foundation
import Training

/// What the wheels offer for a HIIT workout's move: the weights its equipment comes in, times and reps.
public struct MoveWheels: Equatable, Sendable {
    /// Every weight to pick, in pounds, lightest first; empty for a move that can't take one.
    public let loadsLb: [Double]
    /// Times in seconds, shortest first.
    public let seconds: [Int]
    /// Empty for a move only ever done for a time.
    public let reps: [Int]

    private static let dumbbells = [3, 5, 8, 10, 12].map(Double.init) + stride(from: 15.0, through: 315, by: 5)
    /// The sizes kettlebells are sold in, among the round ones.
    private static let kettlebells: [Double] = [9, 13, 18, 26, 35, 44, 53, 62, 70, 80, 88, 97, 106]
    private static let kilos = (1...10).map(Double.init) + stride(from: 12.5, through: 140, by: 2.5)
    private static let kettlebellKilos = Array(stride(from: 4.0, through: 48, by: 2))
    /// Two weights this close are one, kept in pounds after a switch of units.
    private static let slack = 0.05

    /// - Parameter move: its own weight, time or reps are always on the wheels.
    public init(_ exercise: CatalogExercise?, move: HIITMove, unit: WeightUnit = .current) {
        loadsLb = Self.loads(exercise, own: move.loadLb, unit: unit)
        var times = Array(stride(from: 5, through: 120, by: 5)) + Array(stride(from: 135, through: 600, by: 15))
        if case .seconds(let own) = move.amount { times.append(own) }
        seconds = Set(times).sorted()
        let tracking = exercise?.tracking ?? .reps
        let hasReps = [.weightReps, .reps, .assistedReps].contains(tracking)
        reps = hasReps ? Array(1...100) : []
    }

    /// The move as the wheels can show it: its weight on one of theirs, and a time where reps make no sense.
    public func fitted(_ move: HIITMove) -> HIITMove {
        var move = move
        move.loadLb = move.loadLb.flatMap { own in loadsLb.first { abs($0 - own) < Self.slack } }
        if case .reps(let count) = move.amount {
            move.amount = reps.isEmpty ? HIITMove.usualAmount : .reps(min(max(count, 1), reps.count))
        }
        return move
    }

    private static func loads(_ exercise: CatalogExercise?, own: Double?, unit: WeightUnit) -> [Double] {
        // An assisted lift's weight is the machine's help, and cardio has none.
        if exercise?.tracking == .assistedReps || exercise?.tracking == .distanceTime { return [] }
        let isKettlebell = exercise?.equipment.contains("kettlebell") ?? false
        let sizes: [Double] =
            switch unit {
            case .pounds: isKettlebell ? Set(dumbbells + kettlebells).sorted() : dumbbells
            case .kilograms: isKettlebell ? kettlebellKilos : kilos
            }
        let loads = sizes.map(unit.toPounds)
        guard let own, own > 0, !loads.contains(where: { abs($0 - own) < slack }) else { return loads }
        return (loads + [own]).sorted()
    }
}
