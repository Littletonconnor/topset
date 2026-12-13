import Foundation
import Training

/// Add weight and Bodyweight only, from a bodyweight lift's ⋯ menu.
extension WorkoutLog {
    /// Shows the added-weight column on a bodyweight lift, or hides it.
    /// Hiding clears the weight on sets not logged yet; logged sets keep
    /// theirs, so the record shows what was done. The next workout opens the
    /// same way, because it follows whether this one added weight.
    public func setAddsWeight(_ adds: Bool, on exercise: WorkoutExercise, at date: Date = .now) {
        guard let workout = exercise.workout, exercise.canSwitchLoad else { return }
        exercise.chosenLoadMode = adds ? .added : .repsOnly
        if !adds {
            for set in exercise.sets where !set.isLogged && set.loadLb != nil {
                set.loadLb = nil
                set.updatedAt = date
            }
        }
        commit(workout, at: date)
        Diagnostics.note("load mode changed", area: "workout", ["mode": .name(adds ? "added" : "none")])
    }
}
