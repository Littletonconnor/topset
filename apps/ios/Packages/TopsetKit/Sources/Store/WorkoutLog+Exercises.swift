import Foundation
import SwiftData
import Training

/// What the ⋯ menu on an exercise does mid-workout: move it, swap it for
/// another lift, note it, or skip the rest of its sets. Each change is one
/// write, queued for sync like a logged set.
extension WorkoutLog {
    /// Moves an exercise one place up (`-1`) or down (`+1`) in the workout.
    public func move(_ exercise: WorkoutExercise, by offset: Int) {
        guard let workout = exercise.workout else { return }
        var order = workout.orderedExercises
        guard let from = order.firstIndex(where: { $0.id == exercise.id }) else { return }
        let to = from + offset
        guard order.indices.contains(to) else { return }
        order.swapAt(from, to)
        renumber(order)
        commit(workout)
    }

    /// Swaps an exercise for another lift, today only. Sets already logged
    /// stay under the old lift, so the record shows what was really done;
    /// the sets left move to the new one, pre-filled from its own history.
    /// Returns the new exercise, or nil when there is nothing left to move:
    /// a finished lift is done, and Add exercise is the way to do another.
    @discardableResult
    public func swap(_ exercise: WorkoutExercise, for replacement: CatalogExercise, athlete: Athlete?)
        -> WorkoutExercise?
    {
        guard let workout = exercise.workout, replacement.id != exercise.exerciseID else { return nil }
        let left = exercise.orderedSets.filter { !$0.isLogged && $0.type != .warmup }.count
        let keeps = exercise.sets.contains(where: \.isLogged)
        guard left > 0 || !keeps else { return nil }
        let added = add(replacement, to: workout, for: athlete)
        trim(added, to: keeps ? left : max(left, 1))
        added.slotKey = exercise.slotKey
        exercise.slotKey = nil
        var order = workout.orderedExercises.filter { $0.id != added.id }
        let index = (order.firstIndex { $0.id == exercise.id } ?? order.count - 1) + 1
        order.insert(added, at: min(index, order.count))
        if keeps {
            for set in exercise.sets where !set.isLogged { context.delete(set) }
            exercise.plannedSets = exercise.sets.count(where: \.isLogged)
        } else {
            order.removeAll { $0.id == exercise.id }
            context.delete(exercise)
        }
        renumber(order)
        commit(workout)
        return added
    }

    /// Skips what's left of an exercise today: its unlogged sets go, the
    /// logged ones stay. With nothing logged the exercise leaves the workout.
    public func skip(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        guard exercise.sets.contains(where: \.isLogged) else {
            remove(exercise)
            return
        }
        for set in exercise.sets where !set.isLogged { context.delete(set) }
        exercise.plannedSets = exercise.sets.count(where: \.isLogged)
        commit(workout)
    }

    /// A note on one exercise, such as "Left knee, kept it shallow". Your AI
    /// reads it with the sets. Empty clears it.
    public func saveNote(_ note: String, on exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        exercise.note = trimmed.isEmpty ? nil : String(trimmed.prefix(1000))
        commit(workout)
    }

    /// Sets planned but not yet logged across the workout.
    public static func setsLeft(in workout: Workout) -> Int {
        workout.exercises.reduce(0) { total, exercise in total + exercise.sets.count(where: { !$0.isLogged }) }
    }

    private func trim(_ exercise: WorkoutExercise, to count: Int) {
        let working = exercise.orderedSets.filter { $0.type != .warmup }
        for set in working.dropFirst(count) { context.delete(set) }
        exercise.plannedSets = min(exercise.plannedSets, count)
    }

    private func renumber(_ order: [WorkoutExercise]) {
        for (index, entry) in order.enumerated() { entry.position = index + 1 }
    }
}
