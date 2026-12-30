import Foundation
import SwiftData
import Training

extension CatalogExercise {
    /// What the lift is loaded with: which bar, plates or a stack.
    public var kit: LiftKit { LiftKit(equipment: equipment, loadingType: loadingType, tracking: tracking) }
}

extension GymInput {
    /// The gym as this lift meets it: the weight of its own bar, and the
    /// steps of its stack where the lifter's sets show them. Everything that
    /// rounds a lift's weight reads the gym through this. Asking twice changes nothing.
    public func forLift(_ exercise: CatalogExercise?) -> GymInput {
        guard let exercise else { return self }
        var own = forLift(exercise.kit, stack: stacks?[exercise.id])
        own.stacks = nil
        return own
    }

    /// The weight a lift starts from when the lifter first gives it one: its
    /// own bar when that isn't the straight one, else what is nearest the straight bar.
    public func startingLb(_ exercise: CatalogExercise?, unit: WeightUnit = .current) -> Double {
        let own = forLift(exercise)
        if own.barIs == .usual { return own.barLb }
        return Loads.snap(unit.bars[0], loadingType: exercise?.loadingType ?? .barbell, gym: own)
    }
}

extension Athlete {
    /// The gym weights round to: the lifter's default one, or the usual
    /// plates, with the steps of every stack their sets have shown.
    static func gym(of athlete: Athlete?, in context: ModelContext) -> GymInput {
        var gym = athlete?.defaultGym?.input ?? WeightUnit.current.standardGym
        let shown = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.stackStepLb != nil })
        let stats = Diagnostics.attempt { try context.fetch(shown) } ?? []
        let stacks = stats.compactMap { stat in stat.stack.map { (stat.exerciseID, $0) } }
        if !stacks.isEmpty { gym.stacks = Dictionary(stacks) { first, _ in first } }
        return gym
    }
}

extension Profile {
    /// The gym weights round to, with what the lifter's sets show of its stacks.
    public var gym: GymInput { Athlete.gym(of: current(), in: context) }
}
