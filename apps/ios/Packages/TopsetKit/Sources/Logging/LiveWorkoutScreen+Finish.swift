import Store
import SwiftUI

/// Ending the workout: saved with its result, or thrown away.
extension LiveWorkoutScreen {
    func finish() {
        clearAlerts()
        // finish(_:) discards a workout with no working set; askToFinish asks before that.
        if let result = log.finish(workout) {
            onFinished(result)
        } else {
            onDiscarded()
        }
    }

    func discard() {
        clearAlerts()
        log.discard(workout)
        onDiscarded()
    }

    /// Takes the workout off the Lock Screen. A practice one was never there,
    /// and the rest alert waiting may be a real workout's.
    private func clearAlerts() {
        guard practice == nil else { return }
        RestAlert.cancel()
        WorkoutActivity.end(workoutID: workout.id)
    }
}
