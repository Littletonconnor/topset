import Foundation
import Training

extension WorkoutLog {
    /// Marks each program slot in a finished workout as met or missed
    /// against the target it ran with, so a ramping program's next weeks
    /// read two short lists instead of every set. Runs again on every edit
    /// to a finished workout, so the lists never fall behind its sets.
    func judgeSlots(of workout: Workout) {
        var met: [String] = []
        var missed: [String] = []
        for exercise in workout.orderedExercises where exercise.sets.contains(where: \.isLogged) {
            guard let slotKey = exercise.slotKey else { continue }
            Self.met(exercise) ? met.append(slotKey) : missed.append(slotKey)
        }
        workout.slotsMet = met
        workout.slotsMissed = missed
    }

    /// The exercise's logged sets met the reps and RPE it ran with.
    static func met(_ exercise: WorkoutExercise) -> Bool {
        BlockRamp.met(
            reps: exercise.repRange, rpe: exercise.rpeRange, sets: exercise.orderedSets.filter(\.isLogged).map(\.input))
    }
}
