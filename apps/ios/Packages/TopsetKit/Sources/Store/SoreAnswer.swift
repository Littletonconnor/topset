import Foundation
import SwiftData
import Training

/// What to do about a lift that hurts, worked out as the lifter says where.
public struct SoreAnswer: Hashable, Sendable {
    public var spot: SoreSpot
    /// The lift to do instead, and why it's easier there; nil to stop for today.
    public var easier: EasierLift?
    /// The lift has hurt before.
    public var isAgain: Bool

    /// - Parameter exerciseID: the lift that hurts.
    @MainActor
    public init(
        _ spot: SoreSpot, exerciseID: String, in context: ModelContext, defaults: UserDefaults = .standard
    ) {
        self.spot = spot
        let sore = SoreLift.resting(defaults)
        isAgain = SoreLift.find(exerciseID, defaults: defaults) != nil
        let fit = SwapFit.lifter(in: context)
        easier = EasierLift.lift(for: spot, mainMuscle: Catalog.exercise(exerciseID)?.primaryMuscles.first) { id in
            guard id != exerciseID, !sore.contains(id), !fit.removed.contains(id), let lift = Catalog.exercise(id)
            else { return false }
            let isAvoided = lift.movementPattern.map(fit.avoidPatterns.contains) ?? false
            return !isAvoided && (fit.equipment.map { GymGear.missing(lift.equipment, owned: Set($0)).isEmpty } ?? true)
        }
    }
}
