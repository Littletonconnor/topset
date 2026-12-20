import Contracts
import Foundation
import SwiftData
import Training

extension Workout {
    /// Writes a workout from the account back onto the phone, under the
    /// server's ids, so a later edit here replaces the same workout there.
    /// Nothing is queued: the server already has it. A workout written as
    /// finished that the server has no end for ends at its last set.
    @discardableResult
    static func restore(
        _ record: SessionRecord, as status: Workout.Status = .completed, in context: ModelContext
    ) -> Workout {
        let started = record.startedAt ?? record.meta.createdAt
        let workout = Workout(name: record.name, startedAt: started)
        workout.id = record.id.rawValue
        workout.status = status
        workout.localDate = record.localDate
        workout.timeZone = record.tz
        let lastSet = record.exercises.flatMap(\.sets).map(\.completedAt).max()
        workout.endedAt = status == .completed ? record.endedAt ?? lastSet ?? started : nil
        workout.note = record.note
        workout.healthWorkoutID = record.healthWorkoutId
        workout.programID = record.programId
        workout.dayKey = record.dayKey
        workout.rev = record.meta.rev
        workout.createdAt = record.meta.createdAt
        workout.updatedAt = record.meta.updatedAt
        context.insert(workout)
        for item in record.exercises.sorted(by: { $0.position < $1.position }) {
            let exercise = WorkoutExercise(restoring: item)
            exercise.workout = workout
            context.insert(exercise)
            for logged in item.sets.sorted(by: { $0.position < $1.position }) {
                let set = WorkoutSet(restoring: logged)
                set.exercise = exercise
                context.insert(set)
            }
        }
        return workout
    }
}

extension WorkoutExercise {
    convenience init(restoring record: SessionExerciseRecord) {
        let plan = record.prescribed
        let input = PrescriptionInput(
            sets: max(1, plan?.sets ?? record.sets.count(where: { $0.type == .working || $0.type == .failure })),
            reps: plan?.reps.map { Bounds(min: $0.min, max: $0.max) },
            rpe: plan?.rpe.map { Bounds(min: $0.min, max: $0.max) },
            target: plan?.loadLb.map { .load(lb: $0) } ?? .rpe
        )
        self.init(
            exercise: Self.catalogEntry(for: record.exerciseId), position: record.position, plan: input,
            targetLoadLb: plan?.loadLb, lastTime: nil)
        id = record.id.rawValue
        slotKey = record.slotKey
        superset = record.superset
        note = record.note
        run = record.run
    }

    /// The exercise as the catalog knows it. One the phone can't find yet (a
    /// lifter's own, still on its way) keeps its id, so it reads right once
    /// it arrives.
    private static func catalogEntry(for id: String) -> CatalogExercise {
        Catalog.exercise(id)
            ?? CatalogExercise(
                id: id, name: "Exercise", loadingType: .machine, mechanic: .compound, laterality: .bilateral,
                tracking: .weightReps)
    }
}

extension WorkoutSet {
    convenience init(restoring record: LoggedSetRecord) {
        let type = SetType(rawValue: record.type.rawValue) ?? .working
        self.init(
            position: record.position,
            row: Prefill.Row(
                type: type, loadLb: record.loadLb, reps: record.reps, durationS: record.durationS,
                distanceM: record.distanceM))
        id = record.id.rawValue
        rpe = record.rpe
        completedAt = record.completedAt
        via = Via(rawValue: record.loggedVia.rawValue) ?? .row
        plannedLoadLb = record.planned?.loadLb
        plannedReps = record.planned?.reps
        editCount = record.editCount
        createdAt = record.meta.createdAt
        updatedAt = record.meta.updatedAt
    }
}
