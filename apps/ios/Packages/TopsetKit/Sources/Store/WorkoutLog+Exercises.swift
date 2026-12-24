import Foundation
import SwiftData
import Training

/// What the ⋯ menu on an exercise does mid-workout: move it, swap it for
/// another lift, note it, or skip the rest of its sets. Each change is one
/// write, queued for sync like a logged set.
extension WorkoutLog {
    /// Moves an exercise one place up (`-1`) or down (`+1`) in the workout,
    /// past the next lift or the whole next superset. A lift in a superset
    /// moves the superset with it, so a superset never splits.
    public func move(_ exercise: WorkoutExercise, by offset: Int) {
        guard let workout = exercise.workout, offset != 0 else { return }
        var blocks = workout.blocks
        guard let from = blocks.firstIndex(where: { block in block.contains { $0.id == exercise.id } }) else { return }
        let to = from + (offset < 0 ? -1 : 1)
        guard blocks.indices.contains(to) else { return }
        blocks.swapAt(from, to)
        renumber(Array(blocks.joined()))
        commit(workout)
    }

    /// Swaps an exercise for another lift, today only. Sets already logged
    /// stay under the old lift, so the record shows what was really done;
    /// the sets left move to the new one, at the program's reps and effort
    /// when the lift came from one, pre-filled from its own history, or, new to the lifter, from the old lift's strength when the two are related.
    /// Returns the new exercise, or nil when there is nothing left to move:
    /// a finished lift is done, and Add exercise is the way to do another.
    @discardableResult
    public func swap(_ exercise: WorkoutExercise, for replacement: CatalogExercise, athlete: Athlete?)
        -> WorkoutExercise?
    {
        guard let workout = exercise.workout, replacement.id != exercise.exerciseID else { return nil }
        let left = exercise.orderedSets.filter { !$0.isLogged && $0.type.isWork }.count
        let keeps = exercise.sets.contains(where: \.isLogged)
        guard left > 0 || !keeps else { return nil }
        let added =
            addPlanned(replacement, sets: max(left, 1), from: exercise, for: athlete)
            ?? add(replacement, to: workout, for: athlete)
        trim(added, to: keeps ? left : max(left, 1))
        added.slotKey = exercise.slotKey
        added.takeStyle(exercise.schemeSettings)
        added.restSeconds = exercise.restSeconds
        startNear(added, from: exercise)
        exercise.slotKey = nil
        // The new lift takes the old one's place in its superset.
        added.superset = exercise.superset
        added.supersetRestSeconds = exercise.supersetRestSeconds
        exercise.superset = nil
        exercise.supersetRestSeconds = nil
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
        tidySupersets(order)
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

    /// A lift's note from the note sheet, which showed the lift's pinned note
    /// (`editingPin`) or this workout's. Show every time on pins the text to
    /// the exercise for every workout, moving a workout note there; off keeps
    /// it on this workout, moving a pinned note here. A pin goes to the server
    /// with the profile; before onboarding has made a lifter, the note stays
    /// on this workout.
    public func saveNote(_ note: String, everyTime: Bool, on exercise: WorkoutExercise, editingPin: Bool) {
        guard let athlete = Profile(context: context).current() else { return saveNote(note, on: exercise) }
        let id = exercise.exerciseID
        switch (editingPin, everyTime) {
        case (true, true):
            athlete.pin(note, to: id)
        case (true, false):
            athlete.pin(nil, to: id)
            if !note.isEmpty { exercise.note = [exercise.note, note].compactMap(\.self).joined(separator: "\n") }
        case (false, true):
            athlete.pin(note, to: id)
            exercise.note = nil
        case (false, false):
            return saveNote(note, on: exercise)
        }
        // The profile first: the workout's save would take the athlete's change without queuing it.
        Profile(context: context).save()
        saveNote(exercise.note ?? "", on: exercise)
    }

    /// Sets still to do across the workout; a warm-up passed by isn't one.
    public static func setsLeft(in workout: Workout) -> Int {
        workout.exercises.reduce(0) { total, exercise in total + exercise.sets.count(where: \.isToDo) }
    }

    /// True once any set other than a warm-up is logged: what makes a workout worth saving.
    public static func hasWorkingSet(in workout: Workout) -> Bool {
        workout.exercises.contains { exercise in exercise.sets.contains { $0.isLogged && $0.type.isWork } }
    }

    func trim(_ exercise: WorkoutExercise, to count: Int) {
        let working = exercise.orderedSets.filter { $0.type.isWork }
        for set in working.dropFirst(count) { context.delete(set) }
        exercise.plannedSets = min(exercise.plannedSets, count)
    }

    func renumber(_ order: [WorkoutExercise]) {
        for (index, entry) in order.enumerated() { entry.position = index + 1 }
    }
}
