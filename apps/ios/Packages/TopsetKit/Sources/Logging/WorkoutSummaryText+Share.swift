import Store
import Training

/// The pictures the workout summary offers: the workout itself, and the
/// biggest new best when there is one.
extension WorkoutSummaryText {
    /// What Share on the summary offers: the whole workout, then its biggest new best.
    static func shareMoments(_ result: WorkoutResult, workout: SharedWorkout) -> [ShareMoment] {
        let best = result.bests.max { gain($0) < gain($1) }
        return [.workout(workout)]
            + (best.map {
                [
                    .best(
                        SharedBest(
                            exerciseID: $0.exerciseID, name: $0.name, set: $0.best.set, workoutID: workout.workoutID))
                ]
            } ?? [])
    }

    private static func gain(_ best: WorkoutResult.Best) -> Double {
        best.previousLb.map { (best.best.e1rmLb - $0) / max($0, 1) } ?? 0
    }
}
