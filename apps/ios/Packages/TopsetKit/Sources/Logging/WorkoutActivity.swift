import Activities
import ActivityKit
import Foundation
import Store
import SwiftData
import os

/// The running workout on the Lock Screen and in the Dynamic Island. Started
/// when a workout opens, updated from every write, ended on Finish or Discard.
/// Its Log set and +15 s buttons write through `WorkoutLog`, like the dock.
public enum WorkoutActivity {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "live-activity")

    /// What the activity shows for a workout as it stands.
    static func state(of workout: Workout) -> WorkoutActivityAttributes.ContentState {
        let progress = WorkoutProgress(workout)
        let next = progress.current.map { set in
            "\(set.exercise?.name ?? "Next set") \(WorkoutProgress.figure(of: set))"
        }
        return .init(
            name: workout.name,
            setsDone: progress.loggedCount,
            setsTotal: progress.totalCount,
            next: next,
            nextExerciseID: progress.current?.exercise?.exerciseID,
            restEndsAt: workout.restEndsAt,
            restSeconds: workout.restTotalSeconds
        )
    }

    /// Starts the activity for a running workout, or brings it up to date.
    /// Ends any activity left over from another workout, and this one when
    /// the lifter turned Live Activities off in Settings.
    public static func sync(_ workout: Workout, enabled: Bool = true) {
        guard enabled, workout.status == .inProgress else {
            end(workoutID: workout.id)
            return
        }
        let content = ActivityContent(state: state(of: workout), staleDate: nil)
        var current: Activity<WorkoutActivityAttributes>?
        for activity in Activity<WorkoutActivityAttributes>.activities {
            if activity.attributes.workoutID == workout.id {
                current = activity
            } else {
                Task { await activity.end(nil, dismissalPolicy: .immediate) }
            }
        }
        if let current {
            Task { await current.update(content) }
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            let attributes = WorkoutActivityAttributes(workoutID: workout.id, startedAt: workout.startedAt)
            _ = try Activity.request(attributes: attributes, content: content)
        } catch {
            Self.log.error("Could not start the Live Activity: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Ends the workout's activity, or every one when `workoutID` is nil.
    public static func end(workoutID: String? = nil) {
        for activity in Activity<WorkoutActivityAttributes>.activities
        where workoutID == nil || activity.attributes.workoutID == workoutID {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    /// Connects the Live Activity's buttons to the database. Called once at
    /// launch; the buttons act on whichever workout is running.
    public static func install(container: ModelContainer) {
        let actions = LiveWorkoutActions.shared
        actions.logNextSet = {
            let workoutLog = WorkoutLog(context: container.mainContext)
            guard let workout = workoutLog.activeWorkout(), let set = WorkoutProgress(workout).current else { return }
            let athlete = try? container.mainContext.fetch(FetchDescriptor<Athlete>()).first
            workoutLog.log(set, via: .liveActivity, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
            RestNotification.follow(restEndsAt: workout.restEndsAt, exercise: set.exercise?.name, athlete: athlete)
            sync(workout)
        }
        actions.addRest = { seconds in
            let workoutLog = WorkoutLog(context: container.mainContext)
            guard let workout = workoutLog.activeWorkout() else { return }
            workoutLog.adjustRest(of: workout, by: seconds)
            let athlete = try? container.mainContext.fetch(FetchDescriptor<Athlete>()).first
            RestNotification.follow(restEndsAt: workout.restEndsAt, exercise: nil, athlete: athlete)
            sync(workout)
        }
    }
}
