import Contracts
import Foundation
import SwiftData
import Training

extension HistoryImporter {
    /// Writes one imported workout as a finished workout.
    func insert(_ imported: HistoryFile.Workout, batch: String, plan: inout Plan, at date: Date) -> Workout {
        let zone = TimeZone.current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let workout = Workout(name: imported.name, startedAt: imported.startedAt, calendar: calendar)
        workout.status = .completed
        workout.endedAt = imported.endedAt
        workout.note = imported.note
        workout.importID = batch
        workout.createdAt = date
        workout.updatedAt = date
        context.insert(workout)
        for (index, item) in imported.exercises.enumerated() {
            let exercise = catalogExercise(for: item, plan: &plan, at: date)
            let entry = WorkoutExercise(
                exercise: exercise, position: index + 1, plan: Self.plan(of: item), targetLoadLb: nil, lastTime: nil)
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
    /// lifter's own, made once per name in an import.
    func catalogExercise(for item: HistoryFile.Exercise, plan: inout Plan, at date: Date) -> CatalogExercise {
        if let found = plan.exercise(for: item) { return found }
        let key = ExerciseMatch.normalized(item.name)
        if let earlier = plan.made[key] { return earlier }
        let exercise = ExerciseBook(context: context).create(Self.draft(for: item.name), at: date)
        plan.made[key] = exercise
        return exercise
    }

    /// What was done, read back as the plan: working sets and their rep range.
    static func plan(of item: HistoryFile.Exercise) -> PrescriptionInput {
        let working = item.sets.filter { !$0.isWarmup }
        let reps = working.map { Double($0.reps) }
        let range = reps.min().flatMap { low in reps.max().map { Bounds(min: low, max: $0) } }
        return PrescriptionInput(sets: max(1, working.count), reps: range, rpe: nil, target: .rpe)
    }

    /// Words Strong and Hevy put in brackets, checked in this order.
    private static let equipmentWords: [(word: String, equipment: ExerciseEquipment)] = [
        ("smith", .smithMachine), ("barbell", .barbell), ("ez bar", .barbell), ("trap bar", .barbell),
        ("dumbbell", .dumbbell), ("cable", .cable), ("band", .cable), ("kettlebell", .kettlebell),
        ("plate", .plateLoaded), ("machine", .machine), ("bodyweight", .bodyweight), ("weighted", .bodyweight),
        ("assisted", .bodyweight),
    ]

    /// A best guess at an unknown exercise's movement and equipment from its
    /// name, so volume lands on roughly the right muscles.
    static func draft(for name: String) -> ExerciseBook.Draft {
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
