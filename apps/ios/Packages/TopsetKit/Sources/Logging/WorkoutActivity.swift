import Activities
import ActivityKit
import DesignSystem
import Foundation
import Store
import SwiftData
import Training
import UIKit
import os

/// The running workout on the Lock Screen and in the Dynamic Island. Started
/// when a workout opens, updated from every write, ended on Finish or Discard.
/// Its Log set button writes through `WorkoutLog`, like the dock.
public enum WorkoutActivity {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "live-activity")

    /// What the activity shows for a workout as it stands.
    static func state(of workout: Workout) -> WorkoutActivityAttributes.ContentState {
        let progress = WorkoutProgress(workout)
        let effort = EffortScale(workout.modelContext.flatMap { Profile(context: $0).current() })
        return .init(
            name: workout.name,
            setsDone: progress.loggedCount,
            setsTotal: progress.totalCount,
            next: progress.current.map { nextSet($0, in: progress, effort: effort) },
            finished: finished(before: progress),
            restEndsAt: workout.restEndsAt,
            restSeconds: workout.restTotalSeconds
        )
    }

    /// The set the Log button writes, read the way the workout page reads it.
    static func nextSet(_ set: WorkoutSet, in progress: WorkoutProgress, effort: EffortScale = .rpe)
        -> WorkoutActivityAttributes.NextSet
    {
        let exercise = set.exercise
        let sets = progress.entry(exercise?.id)?.sets ?? [set]
        let working = sets.filter { $0.type.isWork }
        let number = set.type.isWork ? (working.firstIndex { $0.id == set.id } ?? 0) + 1 : nil
        let gym = set.modelContext.flatMap { Profile(context: $0).current()?.defaultGym?.input }
        var plates: [Double]?
        if case .bar(let sides) = LiftLoad(
            Catalog.exercise(exercise?.exerciseID ?? ""), loadLb: set.loadLb, gym: gym ?? WeightUnit.current.standardGym
        ) {
            plates = sides
        }
        return .init(
            exercise: exercise?.name ?? String(localized: "Next set"),
            exerciseID: exercise?.exerciseID ?? "",
            number: number,
            count: working.count,
            figure: WorkoutProgress.figure(of: set),
            target: exercise.flatMap { ExerciseReadout.target(reps: $0.repRange, rpe: $0.rpeRange, effort: effort) },
            lastTime: exercise?.lastTime,
            part: set.type.isPart ? (set.type == .drop ? .drop : .mini) : nil,
            missing: SetCheck.missingField(set) == nil ? nil : .number,
            plates: plates, plateSet: WeightUnit.current == .kilograms ? .kilograms : .pounds
        )
    }

    /// "Deadlift done · top set 315 × 5" when the lift last logged is done and
    /// the next set opens another exercise not yet started; nil otherwise.
    static func finished(before progress: WorkoutProgress) -> String? {
        guard let current = progress.current, let done = progress.entry(progress.lastLogged?.exercise?.id),
            done.isDone, let next = progress.entry(current.exercise?.id), next.loggedCount == 0
        else { return nil }
        let working = done.sets.filter { $0.type.isWork }
        let top = working.max { ($0.loadLb ?? 0, $0.reps ?? 0) < ($1.loadLb ?? 0, $1.reps ?? 0) }
        guard let top, top.loadLb != nil else { return String(localized: "\(done.exercise.name) done") }
        let figure = ExerciseReadout.set(loadLb: top.loadLb, reps: top.reps)
        return String(localized: "\(done.exercise.name) done · top set \(figure)")
    }

    /// Starts the activity for a running workout, or brings it up to date.
    /// Ends any activity left over from another workout, and this one when
    /// the lifter turned Live Activities off in Settings. iOS starts one only
    /// while the app is on screen, so a launch in the background leaves it to
    /// the workout screen's next sync on opening.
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
        guard ActivityAuthorizationInfo().areActivitiesEnabled,
            UIApplication.shared.applicationState != .background
        else { return }
        do {
            let attributes = WorkoutActivityAttributes(workoutID: workout.id, startedAt: workout.startedAt)
            _ = try Activity.request(attributes: attributes, content: content)
        } catch {
            Self.log.error("Could not start the Live Activity: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "live-activity.start")
        }
    }

    /// Whether the end of a rest should sound: Sound when rest ends. The app
    /// keeps a Health workout session running only then.
    public static func soundsRestEnd(for athlete: Athlete?) -> Bool { RestAlert.wanted(by: athlete) }

    /// The "Rest over" notification's identifier, which the app keeps out of
    /// its own foreground: the dock says it there.
    public nonisolated static var restOverNotificationID: String { RestAlert.identifier }

    /// Back in the app: a "Rest over" already shown has done its job.
    public static func clearRestOver() { RestAlert.clearDelivered() }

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

    /// Connects the Live Activity's button, Siri, Shortcuts and the controls to
    /// the database. Called once at launch; each acts on whichever workout is running.
    public static func install(container: ModelContainer) {
        let actions = LiveWorkoutActions.shared
        actions.logNextSet = { run(in: container) { QuickActions.logNextSet(in: $0) } }
        actions.startRest = { run(in: container) { QuickActions.startRest(in: $0) } }
        actions.skipRest = { run(in: container) { QuickActions.skipRest(in: $0) } }
    }

    /// Runs one action, then brings the Lock Screen and the rest alert up to date with it.
    private static func run(in container: ModelContainer, _ action: (ModelContext) -> QuickActions.Outcome) -> String {
        let outcome = action(container.mainContext)
        if let workout = outcome.workout {
            let athlete = Profile(context: container.mainContext).current()
            RestAlert.follow(workout, athlete: athlete)
            sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
        }
        return outcome.reply
    }
}
