import Activities
import ActivityKit
import DesignSystem
import Foundation
import Store
import SwiftData
import Training
import os

/// The running workout on the Lock Screen and in the Dynamic Island. Started
/// when a workout opens, updated from every write, ended on Finish or Discard.
/// Its Log set button writes through `WorkoutLog`, like the dock.
public enum WorkoutActivity {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "live-activity")

    /// What the activity shows for a workout as it stands.
    static func state(of workout: Workout) -> WorkoutActivityAttributes.ContentState {
        let progress = WorkoutProgress(workout)
        return .init(
            name: workout.name,
            setsDone: progress.loggedCount,
            setsTotal: progress.totalCount,
            next: progress.current.map { nextSet($0, in: progress) },
            finished: finished(before: progress),
            restEndsAt: workout.restEndsAt,
            restSeconds: workout.restTotalSeconds
        )
    }

    /// The set the Log button writes, read the way the workout page reads it.
    static func nextSet(_ set: WorkoutSet, in progress: WorkoutProgress) -> WorkoutActivityAttributes.NextSet {
        let exercise = set.exercise
        let sets = progress.entry(exercise?.id)?.sets ?? [set]
        let working = sets.filter { $0.type != .warmup }
        let number = set.type == .warmup ? nil : (working.firstIndex { $0.id == set.id } ?? 0) + 1
        return .init(
            exercise: exercise?.name ?? String(localized: "Next set"),
            exerciseID: exercise?.exerciseID ?? "",
            number: number,
            count: working.count,
            figure: WorkoutProgress.figure(of: set),
            target: exercise.flatMap { ExerciseReadout.target(reps: $0.repRange, rpe: $0.rpeRange) },
            lastTime: exercise?.lastTime
        )
    }

    /// "Deadlift done · top set 315 × 5" when the lift last logged is done and
    /// the next set opens another exercise not yet started; nil otherwise.
    static func finished(before progress: WorkoutProgress) -> String? {
        guard let current = progress.current, let done = progress.entry(progress.lastLogged?.exercise?.id),
            done.isDone, let next = progress.entry(current.exercise?.id), next.loggedCount == 0
        else { return nil }
        let working = done.sets.filter { $0.type != .warmup }
        let top = working.max { ($0.loadLb ?? 0, $0.reps ?? 0) < ($1.loadLb ?? 0, $1.reps ?? 0) }
        guard let top, top.loadLb != nil else { return String(localized: "\(done.exercise.name) done") }
        let figure = ExerciseReadout.set(loadLb: top.loadLb, reps: top.reps)
        return String(localized: "\(done.exercise.name) done · top set \(figure)")
    }

    /// Starts the activity for a running workout, or brings it up to date.
    /// Ends any activity left over from another workout, and this one when
    /// the lifter turned Live Activities off in Settings.
    public static func sync(_ workout: Workout, enabled: Bool = true) {
        guard enabled, workout.status == .inProgress else {
            end(workoutID: workout.id)
            return
        }
        let current = state(of: workout)
        let content = ActivityContent(state: current, staleDate: current.staleDate(at: .now))
        let id = workout.id
        Task { await endActivities { $0 != id } }
        if Activity<WorkoutActivityAttributes>.activities.contains(where: { $0.attributes.workoutID == id }) {
            Task { await update(workoutID: id, to: content) }
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            let attributes = WorkoutActivityAttributes(workoutID: workout.id, startedAt: workout.startedAt)
            _ = try Activity.request(attributes: attributes, content: content)
        } catch {
            Self.log.error("Could not start the Live Activity: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "live-activity.start")
        }
    }

    /// The end of a rest, sounded by the activity itself: the screen wakes on
    /// Rest over and the island opens with the set that's up. With sounds off
    /// in Settings it plays the system's alert sound, as the rest notification did.
    static func alertRestOver(_ workout: Workout, sound: Bool) {
        let current = state(of: workout)
        let content = ActivityContent(state: current, staleDate: current.staleDate(at: .now))
        let body = current.next?.alertBody ?? String(localized: "Your next set is ready.")
        let chime = sound ? Chime.restOver.fileName : nil
        let id = workout.id
        Task { await alert(workoutID: id, to: content, body: body, chime: chime) }
        Diagnostics.note("rest over alerted", area: "live-activity", ["sound": .bool(sound)])
    }

    /// Whether the end of a rest should sound: the app keeps a Health workout
    /// session running only then.
    public static func soundsRestEnd(for athlete: Athlete?) -> Bool { RestAlert.wanted(by: athlete) }

    /// Ends the workout's activity, or every one when `workoutID` is nil.
    public static func end(workoutID: String? = nil) {
        Task { await endActivities { workoutID == nil || $0 == workoutID } }
    }

    // ActivityKit's activities are not Sendable, so they are looked up and
    // ended or updated in one place off the main actor, never handed across.

    @concurrent nonisolated private static func endActivities(where shouldEnd: @Sendable (String) -> Bool) async {
        for activity in Activity<WorkoutActivityAttributes>.activities
        where shouldEnd(activity.attributes.workoutID) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    @concurrent nonisolated private static func update(
        workoutID: String, to content: ActivityContent<WorkoutActivityAttributes.ContentState>
    ) async {
        for activity in Activity<WorkoutActivityAttributes>.activities
        where activity.attributes.workoutID == workoutID {
            await activity.update(content)
        }
    }

    @concurrent nonisolated private static func alert(
        workoutID: String, to content: ActivityContent<WorkoutActivityAttributes.ContentState>, body: String,
        chime: String?
    ) async {
        let alert = AlertConfiguration(
            title: "Rest over", body: LocalizedStringResource(stringLiteral: body),
            sound: chime.map { .named($0) } ?? .default)
        for activity in Activity<WorkoutActivityAttributes>.activities
        where activity.attributes.workoutID == workoutID {
            await activity.update(content, alertConfiguration: alert)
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
            // A lift's last set ends the rest: the next exercise follows.
            if RestPolicy.endsLift(set), workout.restEndsAt != nil { workoutLog.endRest(of: workout) }
            workoutLog.log(set, via: .liveActivity, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
            RestAlert.follow(workout, athlete: athlete)
            sync(workout)
        }
    }
}
