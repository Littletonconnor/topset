import Activities
import Foundation
import Store
import SwiftData
import Training

/// Logging and resting without the app on screen: what the Live Activity's
/// button, Siri, Shortcuts, Control Center and the Action button do to the
/// workout running, and the one line Siri answers with. Each writes through
/// the same calls as the dock.
enum QuickActions {
    struct Outcome {
        /// "Logged Barbell Bench Press, set 2 of 4: 185 × 8. Rest 2:30."
        let reply: String
        /// The workout to redraw on the Lock Screen; nil when none runs.
        var workout: Workout?
    }

    /// Logs the next set as planned. A set missing a number logs nothing: it
    /// is typed in the app.
    static func logNextSet(in context: ModelContext, now: Date = .now) -> Outcome {
        let log = WorkoutLog(context: context)
        guard let workout = log.activeWorkout() else { return noWorkout }
        let progress = WorkoutProgress(workout)
        guard let set = progress.current else { return Outcome(reply: nothingLeft(in: progress), workout: workout) }
        let planned = WorkoutActivity.nextSet(set, in: progress)
        let athlete = Profile(context: context).current()
        let logged = log.asOne { log in
            guard SetCheck.log(set, via: .liveActivity, with: log, athlete: athlete) else { return false }
            SetCheck.moveLoads(after: set, with: log)
            return true
        }
        guard logged else {
            let reply = String(localized: "\(planned.heading) needs its numbers. Type them in Topset.")
            return Outcome(reply: reply, workout: workout)
        }
        let follows = resting(workout, now: now) ?? upNext(in: workout)
        return Outcome(reply: String(localized: "Logged \(planned.alertBody) \(follows)"), workout: workout)
    }

    /// Starts the rest of the lift last logged from its full length, whether
    /// or not one is running.
    static func startRest(in context: ModelContext, now: Date = .now) -> Outcome {
        let log = WorkoutLog(context: context)
        guard let workout = log.activeWorkout() else { return noWorkout }
        let progress = WorkoutProgress(workout)
        guard let lift = progress.lastLogged?.exercise ?? progress.current?.exercise else {
            return Outcome(reply: nothingLeft(in: progress), workout: workout)
        }
        let seconds = RestPolicy.fullSeconds(of: lift, athlete: Profile(context: context).current())
        log.startRest(of: workout, seconds: seconds, now: now)
        return Outcome(reply: resting(workout, now: now) ?? upNext(in: workout), workout: workout)
    }

    /// Ends the rest, and names the set that comes next.
    static func skipRest(in context: ModelContext) -> Outcome {
        let log = WorkoutLog(context: context)
        guard let workout = log.activeWorkout() else { return noWorkout }
        log.endRest(of: workout)
        return Outcome(reply: upNext(in: workout), workout: workout)
    }

    private static var noWorkout: Outcome {
        Outcome(reply: String(localized: "Start a workout first."), workout: nil)
    }

    /// "Rest 2:30." while the timer runs.
    private static func resting(_ workout: Workout, now: Date) -> String? {
        guard let endsAt = workout.restEndsAt, endsAt > now else { return nil }
        return String(localized: "Rest \(timeText(Double(workout.restTotalSeconds))).")
    }

    /// "Next: Barbell Row, set 1 of 3: 135 × 8."
    private static func upNext(in workout: Workout) -> String {
        let progress = WorkoutProgress(workout)
        guard let set = progress.current else { return nothingLeft(in: progress) }
        return String(localized: "Next: \(WorkoutActivity.nextSet(set, in: progress).alertBody)")
    }

    private static func nothingLeft(in progress: WorkoutProgress) -> String {
        progress.entries.isEmpty
            ? String(localized: "Add an exercise in Topset first.")
            : String(localized: "Every set is logged. Finish in Topset.")
    }
}
