import Foundation
import SwiftData
import Training

/// Do this again: a past workout started fresh. Not a template: the lifts,
/// their order, their supersets and how many sets each had carry over, and
/// every weight and rep comes from the lift's latest numbers, the same way a
/// lift added by hand gets them, never the old loads.
extension WorkoutLog {
    /// Starts a workout like `past`, or nil while another is running: there is
    /// only ever one. Lifts with no working set logged in `past` are left out.
    @discardableResult
    public func again(_ past: Workout, for athlete: Athlete?, at date: Date = .now) -> Workout? {
        let watch = Stopwatch()
        guard activeWorkout() == nil else { return nil }
        let workout = start(name: past.name, at: date)
        for old in past.orderedExercises {
            let done = old.sets.count(where: { $0.type.isWork && $0.isLogged })
            guard done > 0, let exercise = Catalog.exercise(old.exerciseID) else { continue }
            let entry = add(exercise, to: workout, for: athlete)
            matchWorkingSets(of: entry, to: done)
            entry.superset = old.superset
            entry.supersetRestSeconds = old.supersetRestSeconds
        }
        commit(workout, at: date)
        Diagnostics.timing(
            "workout started again", area: "workout", watch.wait(budget: Budget.openWorkout),
            ["lifts": .int(workout.exercises.count)])
        return workout
    }

    /// More sets copy the last; fewer drop working sets from the end.
    private func matchWorkingSets(of entry: WorkoutExercise, to count: Int) {
        let working = entry.orderedSets.filter { $0.type.isWork }
        if working.count < count {
            for _ in working.count..<count { appendSet(to: entry) }
        } else {
            for set in working.suffix(working.count - count) { context.delete(set) }
        }
        entry.plannedSets = count
    }
}
