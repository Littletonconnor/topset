import Contracts
import Foundation
import SwiftData
import Training
import os

/// The lifter's own exercises: making one in the chooser, and loading them
/// into `Catalog` at launch so every screen finds them by id. Each write
/// returns at once and queues the exercise for sync.
@MainActor
public struct ExerciseBook {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "exercise-book")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// What the New exercise form collects.
    public struct Draft: Sendable {
        public var name: String
        public var movement: ExerciseMovement
        /// The schema's word: "quads".
        public var muscle: String
        public var equipment: ExerciseEquipment
        public var unilateral: Bool
        /// How a set is logged: weight and reps, a hold's seconds, a carry's distance.
        public var tracking: Tracking

        public init(
            name: String, movement: ExerciseMovement, muscle: String, equipment: ExerciseEquipment, unilateral: Bool,
            tracking: Tracking? = nil
        ) {
            self.name = name
            self.movement = movement
            self.muscle = muscle
            self.equipment = equipment
            self.unilateral = unilateral
            self.tracking = tracking ?? equipment.tracking
        }

        /// The loading type the weight step reads: none for a hold or cardio,
        /// a machine's step for an assisted lift's help.
        var loadingType: LoadingType {
            switch tracking {
            case .time, .distanceTime: .time
            case .assistedReps: .machine
            case .weightReps, .reps, .weightTime, .weightDistance: equipment.schema.loading
            }
        }
    }

    /// Makes an exercise and registers it, so it can be picked at once.
    @discardableResult
    public func create(_ draft: Draft, at date: Date = .now) -> CatalogExercise {
        let exercise = Self.make(draft, in: context, at: date)
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save an exercise: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "exercise-book.save")
        }
        Catalog.register([exercise.exercise])
        return exercise.exercise
    }

    /// Inserts an exercise and queues it for sync, without saving or
    /// registering it, so a background import can make one too.
    nonisolated static func make(_ draft: Draft, in context: ModelContext, at date: Date) -> CustomExercise {
        let traits = ExerciseTraits(
            tracking: draft.tracking, loadingType: draft.loadingType,
            laterality: draft.unilateral ? .unilateral : .bilateral)
        let exercise = CustomExercise(
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
            movementPattern: draft.movement.pattern.movement, primaryMuscle: draft.muscle,
            equipment: draft.equipment.schema.equipment, traits: traits, mechanic: draft.movement.mechanic,
            icon: draft.movement.pattern.icon, equipmentBadge: draft.equipment.schema.badge, at: date)
        context.insert(exercise)
        Outbox.enqueue(.putExercise, recordID: exercise.id, in: context, at: date)
        return exercise
    }

    /// Registers every custom exercise on this phone with `Catalog`. Call at launch.
    public func registerAll() {
        let all = Diagnostics.attempt { try context.fetch(FetchDescriptor<CustomExercise>()) } ?? []
        Catalog.register(all.map(\.exercise))
    }
}
