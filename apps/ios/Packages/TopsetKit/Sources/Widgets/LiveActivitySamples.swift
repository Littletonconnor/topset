import Activities
import Foundation

/// A made-up Deadlift day for the Live Activity's previews.
nonisolated enum LiveActivitySamples {
    static let attributes = WorkoutActivityAttributes(
        workoutID: "ses_preview", startedAt: .now.addingTimeInterval(-32 * 60))

    static let deadlift = WorkoutActivityAttributes.NextSet(
        exercise: "Deadlift", exerciseID: "deadlift", number: 2, count: 3, figure: "315 × 5",
        target: "Target 3–5 reps @ 8", lastTime: "305 × 5 · 5 · 4", plates: [45, 45, 45])

    static let ready = WorkoutActivityAttributes.ContentState(
        name: "Deadlift", setsDone: 4, setsTotal: 13, next: deadlift, restEndsAt: nil, restSeconds: 0)

    static let resting = WorkoutActivityAttributes.ContentState(
        name: "Deadlift", setsDone: 4, setsTotal: 13, next: deadlift, restEndsAt: .now.addingTimeInterval(112),
        restSeconds: 180)

    static let restOver = WorkoutActivityAttributes.ContentState(
        name: "Deadlift", setsDone: 4, setsTotal: 13, next: deadlift, restEndsAt: .now.addingTimeInterval(-24),
        restSeconds: 180)

    static let allLogged = WorkoutActivityAttributes.ContentState(
        name: "Deadlift", setsDone: 13, setsTotal: 13, next: nil, restEndsAt: nil, restSeconds: 0)
}
