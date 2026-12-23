import Foundation
import Training

/// The muscle chips above Add exercise, in a program and mid-workout: one tap
/// narrows 1,749 exercises to a body part, the way Fitness and Music filter with
/// a row of chips.
public enum MuscleFilter: String, CaseIterable, Identifiable, Sendable {
    case all, chest, back, legs, shoulders, arms, core

    public var id: Self { self }

    public var title: String {
        switch self {
        case .all: String(localized: "All")
        case .chest: String(localized: "Chest")
        case .back: String(localized: "Back")
        case .legs: String(localized: "Legs")
        case .shoulders: String(localized: "Shoulders")
        case .arms: String(localized: "Arms")
        case .core: String(localized: "Core")
        }
    }

    /// The muscle groups the chip stands for; Legs is quads, hamstrings,
    /// glutes and calves.
    private var groups: Set<MuscleGroup> {
        switch self {
        case .all: Set(MuscleGroup.allCases)
        case .chest: [.chest]
        case .back: [.back]
        case .legs: [.quads, .hamstrings, .glutes, .calves]
        case .shoulders: [.shoulders]
        case .arms: [.arms]
        case .core: [.core]
        }
    }

    /// The lift that stands for the chip in pictures.
    public var liftID: String {
        switch self {
        case .all: "clean-and-press"
        case .chest: MuscleGroup.chest.liftID
        case .back: MuscleGroup.back.liftID
        case .legs: MuscleGroup.quads.liftID
        case .shoulders: MuscleGroup.shoulders.liftID
        case .arms: MuscleGroup.arms.liftID
        case .core: MuscleGroup.core.liftID
        }
    }

    /// True when one of the exercise's primary muscles is in the chip's
    /// groups. All lets every exercise through, cardio included.
    public func includes(_ primaryMuscles: [String]) -> Bool {
        if self == .all { return true }
        return primaryMuscles.contains { name in
            guard let group = Muscle(rawValue: name)?.group else { return false }
            return groups.contains(group)
        }
    }

    /// The bundled catalog under this chip, filtered once per chip, so a
    /// chip tap only swaps a list.
    public var catalog: [CatalogExercise] { Self.catalogs[self] ?? Catalog.all }

    private static let catalogs: [MuscleFilter: [CatalogExercise]] = Dictionary(
        uniqueKeysWithValues: allCases.map { filter in
            (filter, Catalog.all.filter { filter.includes($0.primaryMuscles) })
        }
    )
}
