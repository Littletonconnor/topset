import Foundation
import SwiftData
import Training

/// A finished workout's lift with copies of its sets to change. Nothing in
/// the workout moves until `WorkoutLog.save(_:to:)`, so closing the page keeps it as it was.
public struct LiftEdit: Identifiable {
    public let exercise: WorkoutExercise
    public var sets: [WorkoutSet]
    public var id: String { exercise.id }

    /// Appends a set like the last one, logged when it was.
    public mutating func addSet() {
        let row = sets.last?.row ?? Prefill.Row(type: .working, loadLb: nil, reps: nil)
        let set = WorkoutSet(position: sets.count + 1, row: row)
        if !set.type.isWork { set.type = .working }
        set.completedAt = sets.last?.completedAt ?? exercise.workout?.endedAt ?? exercise.workout?.startedAt
        sets.append(set)
    }

    /// Whether any number, set or count differs from what the workout has.
    var isChanged: Bool {
        let saved = exercise.orderedSets.filter(\.isLogged)
        return saved.map(\.id) != sets.map(\.id)
            || zip(saved, sets).contains { $0.input != $1.input || $0.loadInDoubt != $1.loadInDoubt }
    }
}

extension WorkoutLog {
    /// A finished workout's lifts to edit, in order, each with copies of its logged sets.
    public static func edits(of workout: Workout) -> [LiftEdit] {
        workout.orderedExercises.map { exercise in
            LiftEdit(
                exercise: exercise,
                sets: exercise.orderedSets.filter(\.isLogged).compactMap { DeletedSet($0)?.remade() })
        }
    }

    public static func isChanged(_ edits: [LiftEdit]) -> Bool { edits.contains(where: \.isChanged) }

    /// Writes the edited sets to a finished workout and queues it for sync.
    /// Returns the lifts whose figures need `refigure(_:)`; none when nothing changed or no set would be left.
    @discardableResult
    public func save(_ edits: [LiftEdit], to workout: Workout, at date: Date = .now) -> Set<String> {
        let changed = edits.filter(\.isChanged)
        guard !changed.isEmpty, edits.contains(where: { $0.sets.contains { $0.type.isWork } }) else { return [] }
        let lifts = Set(changed.map(\.exercise.exerciseID))
        for edit in changed { write(edit, at: date) }
        let emptied = Set(changed.filter(\.sets.isEmpty).map(\.id))
        if !emptied.isEmpty {
            for edit in changed where emptied.contains(edit.id) { context.delete(edit.exercise) }
            tidySupersets(workout.orderedExercises.filter { !emptied.contains($0.id) })
        }
        commit(workout, at: date)
        Diagnostics.note("workout edited", area: "workout", ["exercises": .int(changed.count)])
        return lifts
    }

    private func write(_ edit: LiftEdit, at date: Date) {
        let saved = Dictionary(edit.exercise.sets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let kept = Set(edit.sets.map(\.id))
        for set in edit.exercise.sets where !kept.contains(set.id) { context.delete(set) }
        for (index, copy) in edit.sets.enumerated() {
            guard let set = saved[copy.id] else {
                copy.position = index + 1
                insertSet(copy, into: edit.exercise)
                continue
            }
            set.position = index + 1
            guard set.input != copy.input || set.loadInDoubt != copy.loadInDoubt else { continue }
            let retyped = set.loadLb != copy.loadLb
            set.loadLb = copy.loadLb
            set.reps = copy.reps
            set.durationS = copy.durationS
            set.distanceM = copy.distanceM
            set.rpe = copy.rpe
            set.loadInDoubt = copy.loadInDoubt
            if retyped { judgeLoad(of: set) }
            set.editCount += 1
            set.updatedAt = date
        }
    }

    /// Works the lifts' next targets and bests out again after a workout
    /// changed or left. The bests read each lift's whole history, so they are
    /// found off the main actor.
    public func refigure(_ lifts: Set<String>) async {
        guard !lifts.isEmpty else { return }
        let bests = await ExerciseBests.load(for: lifts, from: context.container)
        for id in lifts.sorted() {
            rebuildStats(for: [id], bests: bests)
            await Task.yield()
        }
        save()
    }
}
