import Foundation
import Training

/// The rest timer between sets: nudged from the dock or the Live Activity, or ended early.
extension WorkoutLog {
    /// Nudges the running rest timer by ±15 s; it never goes below now.
    public func adjustRest(of workout: Workout, by seconds: Int, now: Date = .now) {
        guard let ends = workout.restEndsAt else { return }
        let moved = ends.addingTimeInterval(TimeInterval(seconds))
        workout.restEndsAt = max(moved, now)
        workout.restTotalSeconds = max(1, workout.restTotalSeconds + seconds)
        save()
    }

    /// Sets the running rest to a preset: that much left from now, out of
    /// that much, so a tap on 1:00 reads 1:00 whatever was left before.
    public func restartRest(of workout: Workout, seconds: Int, now: Date = .now) {
        guard workout.restEndsAt != nil else { return }
        startRest(of: workout, seconds: seconds, now: now)
    }

    /// Starts a rest of that length from now, in place of any running.
    public func startRest(of workout: Workout, seconds: Int, now: Date = .now) {
        guard seconds > 0 else { return }
        workout.restEndsAt = now.addingTimeInterval(TimeInterval(seconds))
        workout.restTotalSeconds = seconds
        save()
    }

    /// Keeps a rest length picked in the timer for the lift's sets still to
    /// come today, or for its superset's rounds. The short pauses around
    /// warm-ups, mini sets and drops keep their own.
    public func keepRest(_ seconds: Int, after set: WorkoutSet?) {
        guard let set, keepsRest(after: set), seconds > 0, let lift = set.exercise, let workout = lift.workout else {
            return
        }
        if lift.isCircuit {
            let betweenMoves = SupersetOrder.roundContinues(after: set)
            for each in lift.supersetLifts {
                if betweenMoves { each.circuitRestSeconds = seconds } else { each.supersetRestSeconds = seconds }
            }
        } else if lift.superset != nil {
            for each in lift.supersetLifts { each.supersetRestSeconds = seconds }
        } else {
            lift.restSeconds = seconds
        }
        commit(workout)
    }

    /// Whether a rest length picked after `set` holds for the sets still to come, or only for this rest.
    public func keepsRest(after set: WorkoutSet) -> Bool {
        guard set.type != .warmup, let lift = set.exercise else { return false }
        return lift.superset != nil || plannedParts(after: set).isEmpty
    }

    public func endRest(of workout: Workout) {
        workout.restEndsAt = nil
        save()
    }
}
