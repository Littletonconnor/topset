import Foundation

/// The notification that asks about a workout left running.
extension WorkoutLog {
    /// Moves "Upper B is still running" to hours after the latest set, or
    /// takes it back with nil.
    func followStillRunning(_ workout: Workout? = nil, from date: Date?) {
        let athlete = Profile(context: context).current()
        // A practice workout says nothing, and leaves the real one's reminder as it is.
        guard athlete?.isPracticing != true else { return }
        let enabled = athlete?.preferences?.notifyStillRunning ?? true
        let next = workout?.orderedExercises.first { $0.sets.contains(where: \.isToDo) }
        let message = workout.map { workout in
            // With no working set there is nothing to save, so it only opens the workout.
            AppNotifications.stillRunning(
                workout: workout.name, next: next?.name, finishing: Self.hasWorkingSet(in: workout) ? workout.id : nil)
        }
        AppNotifications.followWorkout(message, lastActivity: date, enabled: enabled, now: date ?? .now)
    }

    /// Keep going on "still running": it asks again hours from now. One
    /// already finished or thrown away has nothing to ask about.
    public func keepGoing(_ workoutID: String, at now: Date = .now) {
        guard let workout = workout(workoutID), workout.status == .inProgress else { return }
        followStillRunning(workout, from: now)
    }
}
