import Foundation
import SwiftData

/// What finishing a workout does after its save, for one the app was closed on in between, or that was finished
/// on another phone.
extension WorkoutLog {
    /// How far back a finished workout is still listened to.
    private static let unheardDays = 7.0

    /// Hands the last finished workouts' maxes to the program and the max day, unless they have them, and takes
    /// back a reminder about a workout no longer running. Writes nothing when Finish got to the end.
    public func hearUnheard(at date: Date = .now) {
        if activeWorkout() == nil { followStillRunning(from: nil) }
        let since = date.addingTimeInterval(-Self.unheardDays * 86_400)
        if let run = MaxDayRun.read(defaults), !run.isDone, let workout = run.workoutID.flatMap(workout),
            workout.status == .completed, workout.startedAt >= since
        {
            hearMaxDay(workout, at: date)
        }
        var latest = WorkoutQuery.completed(in: DateInterval(start: since, end: max(date, since)))
        latest.fetchLimit = 1
        guard let workout = Diagnostics.attempt({ try context.fetch(latest) })?.first else { return }
        hearMaxDay(workout, at: date)
        ProgramBook(context: context, defaults: defaults).fillMaxes(after: workout, at: date)
    }
}
