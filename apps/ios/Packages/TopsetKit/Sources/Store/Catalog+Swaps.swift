import Foundation
import SwiftData
import Training

/// What a swap must fit: the gym's equipment, the lifter's limits, and the
/// lifts they have logged, which rank first among equals.
public struct SwapFit: Sendable {
    /// Catalog equipment names the gym has; nil means any gym.
    public var equipment: [String]?
    public var avoidPatterns: [String]
    public var logged: Set<String>

    public init(equipment: [String]? = nil, avoidPatterns: [String] = [], logged: Set<String> = []) {
        self.equipment = equipment
        self.avoidPatterns = avoidPatterns
        self.logged = logged
    }

    /// No gym, limits or history: any lift of the same muscle.
    public static let any = SwapFit()

    /// The lifter's default gym, their limits and every lift they have logged.
    @MainActor
    public static func lifter(in context: ModelContext) -> SwapFit {
        let athlete = Profile(context: context).current()
        let gym = athlete?.defaultGym?.equipment
        let limits = athlete?.limits ?? []
        let logged = (try? context.fetch(FetchDescriptor<ExerciseStats>()))?.map(\.exerciseID) ?? []
        return SwapFit(
            equipment: gym.map(catalogEquipment),
            avoidPatterns: Swaps.avoidedPatterns(limits.map { ($0.area, $0.note) }),
            logged: Set(logged))
    }

    /// A gym's switches as catalog equipment names, with the gear each implies:
    /// an incline needs a bench, a rope a cable, a plate-loaded machine a machine.
    static func catalogEquipment(_ gym: Set<GymEquipment>) -> [String] {
        var names = gym.map(\.rawValue) + ["box"]
        if gym.contains(.bench) { names.append("incline_bench") }
        if gym.contains(.cable) { names.append("rope_attachment") }
        if gym.contains(.machine) { names.append("plate_loaded_machine") }
        return names.sorted()
    }
}

extension Catalog {
    /// Lifts to swap in for this one, best first: the same main muscle, then
    /// the same movement, then lifts done before, then lifts that work the
    /// muscle at long lengths, each fitting the gym and the lifter's limits.
    public static func alternatives(to id: String, limit: Int = 12, fit: SwapFit = .any) -> [CatalogExercise] {
        guard let original = exercise(id) else { return [] }
        let pool = all + customExercises
        let limits = Swaps.Limits(
            equipment: fit.equipment, avoidPatterns: fit.avoidPatterns, logged: fit.logged, limit: limit)
        return Swaps.candidates(for: original.swapInput, in: pool.map(\.swapInput), limits: limits)
            .compactMap { exercise($0.id) }
    }
}

extension CatalogExercise {
    /// The lift as swaps read it.
    var swapInput: Swaps.Exercise {
        Swaps.Exercise(
            id: id, movementPattern: movementPattern ?? "", primaryMuscles: primaryMuscles, equipment: equipment,
            loadingType: loadingType.rawValue, tracking: tracking.rawValue)
    }
}
