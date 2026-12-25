import Contracts
import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// What a write did, for the main actor to finish: the batch, the
    /// exercises whose figures need working out again, and the lifter's own
    /// exercises it made.
    struct Written: Sendable {
        var batchID: String
        var touched: Set<String>
        var made: [CatalogExercise]
        /// The touched lifts' bests, read by the model actor that wrote them; empty when written on the main actor.
        var bests: [String: ExerciseBest] = [:]
    }

    /// Writes the plan's workouts into `batch`, which is already in
    /// `context`, and queues each for sync. Pure apart from `context`, so a
    /// background model actor can run it.
    nonisolated static func write(_ plan: Plan, into batch: ImportBatch, in context: ModelContext) -> Written {
        var plan = plan
        var touched: Set<String> = []
        var unsure: [String: ImportedName] = [:]
        for imported in plan.fresh {
            let workout = insert(imported, batch: batch, plan: &plan, in: context)
            touched.formUnion(workout.exercises.map(\.exerciseID))
            for (item, entry) in zip(imported.exercises, workout.orderedExercises) where plan.isUnsure(item) {
                let empty = ImportedName(
                    name: item.name, exerciseID: entry.exerciseID, isOwn: plan.exercise(for: item) == nil, sets: 0,
                    entries: [])
                // Two spellings of one name are one question.
                unsure[ExerciseMatch.normalized(item.name), default: empty].sets += item.sets.count
                unsure[ExerciseMatch.normalized(item.name)]?.entries.append(entry.id)
            }
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: batch.importedAt)
        }
        batch.names = unsure.values.sorted { $0.sets > $1.sets || ($0.sets == $1.sets && $0.name < $1.name) }
        return Written(batchID: batch.id, touched: touched, made: Array(plan.made.values))
    }

    /// Writes one imported workout as a finished workout.
    nonisolated static func insert(
        _ imported: HistoryFile.Workout, batch: ImportBatch, plan: inout Plan, in context: ModelContext
    ) -> Workout {
        let date = batch.importedAt
        let zone = TimeZone.current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let workout = Workout(name: imported.name, startedAt: imported.startedAt, calendar: calendar)
        workout.status = .completed
        workout.endedAt = imported.endedAt
        workout.note = imported.note
        workout.importID = batch.id
        workout.createdAt = date
        workout.updatedAt = date
        context.insert(workout)
        for (index, item) in imported.exercises.enumerated() {
            let exercise = catalogExercise(for: item, plan: &plan, at: date, in: context)
            let entry = WorkoutExercise(
                exercise: exercise, position: index + 1, plan: Self.plan(of: item), targetLoadLb: nil, lastTime: nil)
            entry.superset = item.superset
            entry.workout = workout
            context.insert(entry)
            for (position, logged) in item.sets.enumerated() {
                let set = WorkoutSet(imported: logged, position: position + 1, at: imported.startedAt, offset: position)
                set.exercise = entry
                context.insert(set)
            }
        }
        return workout
    }

    /// The exercise the plan chose for a name, or a new exercise of the
    /// lifter's own, made once per name in an import. Its creation time is the
    /// import's, which is how undo finds the exercises an import made.
    nonisolated static func catalogExercise(
        for item: HistoryFile.Exercise, plan: inout Plan, at date: Date, in context: ModelContext
    ) -> CatalogExercise {
        if let found = plan.exercise(for: item) { return found }
        let key = ExerciseMatch.normalized(item.name)
        if let earlier = plan.made[key] { return earlier }
        let exercise = ExerciseBook.make(Self.draft(for: item.name), in: context, at: date).exercise
        plan.made[key] = exercise
        return exercise
    }

    /// What was done, read back as the plan: working sets and their rep range.
    nonisolated static func plan(of item: HistoryFile.Exercise) -> PrescriptionInput {
        let working = item.sets.filter { !$0.isWarmup }
        let reps = working.map { Double($0.reps) }
        let range = reps.min().flatMap { low in reps.max().map { Bounds(min: low, max: $0) } }
        return PrescriptionInput(sets: max(1, working.count), reps: range, rpe: nil, target: .rpe)
    }

    /// Words Strong and Hevy put in brackets, checked in this order.
    private nonisolated static let equipmentWords: [(word: String, equipment: ExerciseEquipment)] = [
        ("smith", .smithMachine), ("barbell", .barbell), ("ez bar", .barbell), ("trap bar", .barbell),
        ("dumbbell", .dumbbell), ("cable", .cable), ("band", .cable), ("kettlebell", .kettlebell),
        ("plate", .plateLoaded), ("machine", .machine), ("bodyweight", .bodyweight), ("weighted", .bodyweight),
        ("assisted", .bodyweight),
    ]

    /// A best guess at an unknown exercise's movement and equipment from its
    /// name, so volume lands on roughly the right muscles.
    nonisolated static func draft(for name: String) -> ExerciseBook.Draft {
        let (base, equipmentName) = ExerciseMatch.split(name)
        let movement = ExerciseMovement.guess(from: base)
        let words = equipmentName ?? base
        let equipment = equipmentWords.first { words.contains($0.word) }?.equipment ?? .machine
        let unilateral = ["single", "one arm", "one leg", "unilateral"].contains { base.contains($0) }
        return ExerciseBook.Draft(
            name: String(name.prefix(80)), movement: movement, muscle: movement.muscle, equipment: equipment,
            unilateral: unilateral)
    }
}
