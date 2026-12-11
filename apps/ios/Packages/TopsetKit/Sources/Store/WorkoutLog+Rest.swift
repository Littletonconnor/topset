import Foundation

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

    public func endRest(of workout: Workout) {
        workout.restEndsAt = nil
        save()
    }
}
