import Foundation
import Store
import SwiftUI

/// Leaving the workout: minimized to come back to, saved with its result, or thrown away.
extension LiveWorkoutScreen {
    /// Closes to the bar above the tabs, with what was typed on the set.
    func minimize() {
        putKeypadAway()
        onMinimize()
    }

    /// Opens on the lift that was on screen, a hold still counting, when this
    /// workout was minimized or the app ended; else on the lift with the next set.
    func openWhereLeft(_ progress: WorkoutProgress) {
        open = firstLift(progress)
        didOpen = true
        guard let running = keptPlace?.hold(in: progress, at: .now) else { return }
        hold = running
        Diagnostics.note("hold picked up again", area: "workout", ["seconds": .double(running.held(at: .now))])
    }

    /// The lift the workout opens on.
    func firstLift(_ progress: WorkoutProgress) -> String? {
        keptPlace.map { $0.opening(in: progress) } ?? progress.opening
    }

    private var keptPlace: WorkoutPlace? { practice == nil ? .kept(for: workout.id) : nil }

    /// What `WorkoutPlace` keeps as the lifter moves about the workout.
    func place(in progress: WorkoutProgress) -> WorkoutPlace {
        WorkoutPlace(workoutID: workout.id, liftID: open, lastLoggedID: progress.lastLogged?.id, hold: hold)
    }

    func finish() {
        putKeypadAway()
        clearAlerts()
        // finish(_:) discards a workout with no working set; askToFinish asks before that.
        if let result = log.finish(workout) {
            onFinished(result)
        } else {
            onDiscarded()
        }
    }

    func discard() {
        typing = nil
        clearAlerts()
        log.discard(workout)
        onDiscarded()
    }

    /// Takes the workout off the Lock Screen and forgets its place. A practice
    /// one was never there, and the rest alert waiting may be a real workout's.
    private func clearAlerts() {
        guard practice == nil else { return }
        hold = nil
        WorkoutPlace.forget()
        RestAlert.cancel()
        WorkoutActivity.end(workoutID: workout.id)
    }
}
