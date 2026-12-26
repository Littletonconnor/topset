import Foundation

extension WorkoutLog {
    /// The workout to open again, or nil. One of the program's days started on
    /// an earlier day with nothing logged is thrown away first: it would open
    /// in place of today for as long as nobody finished it, and Start makes the
    /// same workout again. One with a set, or built by hand, is always kept.
    public func workoutToResume(at now: Date = .now) -> Workout? {
        guard let running = activeWorkout() else { return nil }
        guard Self.isForgotten(running, at: now) else { return running }
        discard(running)
        Diagnostics.note("forgotten workout cleared", area: "workout")
        return nil
    }

    /// Whether `workoutToResume` would throw it away.
    public static func isForgotten(_ workout: Workout, at now: Date = .now) -> Bool {
        workout.programID != nil && !Calendar.current.isDate(workout.startedAt, inSameDayAs: now)
            && now.timeIntervalSince(workout.startedAt) > AppNotifications.stillRunningAfter
            && !workout.exercises.contains { $0.sets.contains(where: \.isLogged) }
    }

    /// When a workout ended: at Finish, or with its last set when the lifter
    /// forgot to finish and came back hours later, so a night isn't training.
    static func end(of lifts: [WorkoutExercise], finishedAt date: Date) -> Date {
        guard let last = lifts.flatMap(\.sets).compactMap(\.completedAt).max(),
            date.timeIntervalSince(last) > AppNotifications.stillRunningAfter
        else { return date }
        return last
    }
}
