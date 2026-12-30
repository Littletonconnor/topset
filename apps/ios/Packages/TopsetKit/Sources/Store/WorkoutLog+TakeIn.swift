import Contracts
import Foundation
import SwiftData
import Training

/// Another phone's changes to a workout this phone holds. They are written
/// onto the rows already here, so an open screen follows along, and only
/// where they differ: a set planned here keeps its place, numbers and page.
extension WorkoutLog {
    /// Puts the server's copy together with this phone's (`SessionMerge`) and
    /// writes what that changes here. Queues nothing: the caller knows
    /// whether the server has it all. Returns the lifts whose figures need
    /// working out again (a running workout's wait until it is finished), or
    /// nil when it could not be saved here, so the caller doesn't take the
    /// server's sets for ones deleted on this phone.
    func takeIn(_ theirs: SessionRecord, base: SessionRecord?) -> Set<String>? {
        guard let workout = workout(theirs.id.rawValue),
            let mine = Diagnostics.attempt({
                try SessionRecord(workout: workout, athleteID: theirs.meta.athleteId)?.asSent()
            }) ?? nil
        else { return nil }
        let merged = SessionMerge(base: base, mine: mine, theirs: theirs).merged
        guard merged.trained != mine.trained else { return [] }
        let finishes = merged.status == .completed && workout.status == .inProgress
        write(merged, over: mine, to: workout)
        takeLifts(of: merged, over: mine, into: workout)
        if finishes { close(workout) }
        workout.touch()
        save()
        if workout.status == .completed {
            // After the save, which takes the deleted rows out of the lifts.
            judgeSlots(of: workout)
            save()
        }
        guard !context.hasChanges else { return nil }
        if finishes { followStillRunning(from: nil) }
        return workout.status == .completed ? merged.liftsChanged(from: mine) : []
    }

    /// The workout's own fields. Each is written only when it changed:
    /// `mine` is cut to fit the wire, and what is here is not.
    private func write(_ merged: SessionRecord, over mine: SessionRecord, to workout: Workout) {
        if merged.name != mine.name { workout.name = merged.name }
        if merged.note != mine.note { workout.note = merged.note }
        if merged.localDate != mine.localDate { workout.localDate = merged.localDate }
        if merged.tz != mine.tz { workout.timeZone = merged.tz }
        if merged.startedAt != mine.startedAt, let started = merged.startedAt { workout.startedAt = started }
        if merged.endedAt != mine.endedAt { workout.endedAt = merged.endedAt }
        if merged.healthWorkoutId != mine.healthWorkoutId { workout.healthWorkoutID = merged.healthWorkoutId }
        if workout.programID == nil, let program = merged.programId {
            workout.programID = program
            workout.dayKey = merged.dayKey
        }
        if merged.status == .completed { workout.take(.completed, at: \.status) }
    }

    /// Finished on another phone: rows never logged go, as Finish does here.
    private func close(_ workout: Workout) {
        workout.restEndsAt = nil
        UnstartedLifts.forget(workout.id, in: defaults)
        for exercise in workout.exercises where !exercise.isDeleted {
            let logged = exercise.sets.contains { $0.isLogged && !$0.isDeleted }
            for set in exercise.sets where !set.isLogged { context.delete(set) }
            if !logged { context.delete(exercise) }
        }
    }

    // MARK: Lifts

    private func takeLifts(of merged: SessionRecord, over mine: SessionRecord, into workout: Workout) {
        let before = Dictionary(mine.exercises.map { ($0.id, $0) }) { first, _ in first }
        let known = Set(merged.exercises.map(\.id.rawValue))
        for record in merged.exercises {
            let exercise = lift(for: record, in: workout, known: known)
            if let own = before[record.id] {
                write(record, over: own, to: exercise)
            } else if let note = record.note {
                exercise.note = note
            }
            takeSets(of: record, over: before[record.id]?.sets ?? [], into: exercise)
        }
        for gone in mine.exercises where !known.contains(gone.id.rawValue) {
            guard let exercise = workout.exercises.first(where: { $0.id == gone.id.rawValue }) else { continue }
            if workout.status == .completed {
                context.delete(exercise)
            } else {
                for set in exercise.sets where set.isLogged { unlogTaken(set) }
            }
        }
        let order = merged.exercises.map(\.id.rawValue)
        let rows = workout.orderedExercises.filter { !$0.isDeleted }
        for (place, exercise) in Self.arranged(rows, by: order, id: \.id).enumerated() {
            exercise.take(place + 1, at: \.position)
        }
    }

    /// The row a lift is written to: its own, one planned here and not begun
    /// for the same exercise, or a new one after the lifts done so far.
    private func lift(for record: SessionExerciseRecord, in workout: Workout, known: Set<String>) -> WorkoutExercise {
        let id = record.id.rawValue
        if let own = workout.exercises.first(where: { $0.id == id }) { return own }
        let planned = workout.orderedExercises.first {
            $0.exerciseID == record.exerciseId && !known.contains($0.id) && !$0.sets.contains(where: \.isLogged)
        }
        if let planned {
            planned.id = id
            return planned
        }
        let added = WorkoutExercise(restoring: record)
        let begun = workout.orderedExercises.last { $0.sets.contains(where: \.isLogged) }
        let position = (begun?.position ?? 0) + 1
        for later in workout.exercises where later.position >= position { later.position += 1 }
        added.position = position
        added.workout = workout
        context.insert(added)
        return added
    }

    private func write(
        _ record: SessionExerciseRecord, over mine: SessionExerciseRecord, to exercise: WorkoutExercise
    ) {
        if record.exerciseId != mine.exerciseId {
            exercise.exerciseID = record.exerciseId
            exercise.name = Catalog.exercise(record.exerciseId)?.name ?? exercise.name
        }
        if exercise.slotKey == nil, let slot = record.slotKey { exercise.slotKey = slot }
        if record.superset != mine.superset { exercise.superset = record.superset }
        if record.note != mine.note { exercise.note = record.note }
        if record.run != mine.run { exercise.run = record.run }
        if record.circuit != mine.circuit { exercise.circuit = record.circuit }
    }

    // MARK: Sets

    private func takeSets(
        of record: SessionExerciseRecord, over mine: [LoggedSetRecord], into exercise: WorkoutExercise
    ) {
        let before = Dictionary(mine.map { ($0.id, $0) }) { first, _ in first }
        let kept = Set(record.sets.map(\.id))
        for logged in record.sets {
            let id = logged.id.rawValue
            let own = exercise.sets.first { $0.id == id }
            if let own, let mine = before[logged.id] {
                if logged != mine { own.take(logged, over: mine) }
            } else if let row = own ?? plannedRow(for: logged, in: exercise) {
                row.fill(from: logged)
            } else {
                insertAfterLogged(WorkoutSet(restoring: logged), into: exercise)
            }
        }
        for gone in exercise.sets where gone.isLogged {
            guard let id = SetID(rawValue: gone.id), before[id] != nil, !kept.contains(id) else { continue }
            if exercise.workout?.status == .completed { context.delete(gone) } else { unlogTaken(gone) }
        }
        let rows = exercise.orderedSets.filter { !$0.isDeleted }
        for (place, set) in Self.arranged(rows, by: record.sets.map(\.id.rawValue), id: \.id).enumerated() {
            set.take(place + 1, at: \.position)
        }
    }

    /// The next row of the same kind still to do here: the set the other phone just did.
    private func plannedRow(for logged: LoggedSetRecord, in exercise: WorkoutExercise) -> WorkoutSet? {
        guard exercise.workout?.status == .inProgress else { return nil }
        return exercise.orderedSets.first { !$0.isLogged && $0.type.rawValue == logged.type.rawValue }
    }

    private func insertAfterLogged(_ set: WorkoutSet, into exercise: WorkoutExercise) {
        let position = (exercise.orderedSets.last { $0.isLogged }?.position ?? 0) + 1
        for later in exercise.sets where later.position >= position { later.position += 1 }
        set.position = position
        insertSet(set, into: exercise)
    }

    /// Taken back or deleted on the other phone: here it is still to do.
    /// Taken back on the other phone, the row is to do again on both. It gets an id of its own here, so a
    /// set each phone then logs in it is two sets, not one that both changed.
    private func unlogTaken(_ set: WorkoutSet) {
        set.id = SetID().rawValue
        set.completedAt = nil
        set.rpe = nil
    }

    /// `rows` with the ones named in `order` in that order, among the places
    /// they already have, so rows only this phone has stay where they are.
    static func arranged<Row>(_ rows: [Row], by order: [String], id: (Row) -> String) -> [Row] {
        let byID = Dictionary(rows.map { (id($0), $0) }) { first, _ in first }
        var next = order.compactMap { byID[$0] }.makeIterator()
        let named = Set(order)
        return rows.map { row in named.contains(id(row)) ? next.next() ?? row : row }
    }
}
