import Foundation
import Store
import SwiftData
import Training
import WatchSync

/// The running workout for the Apple Watch: the copy it shows, and what the
/// lifter does there, written through the same calls as the phone's own taps.
public enum WatchWorkout {
    /// The workout as the Watch holds it: its sets in the order they are done.
    public static func copy(of workout: Workout, athlete: Athlete?) -> WorkoutCopy {
        let blocks = workout.blocks
        let gym = workout.modelContext.map { Profile(context: $0).gym } ?? WeightUnit.current.standardGym
        var copy = WorkoutCopy(
            id: workout.id, name: workout.name, startedAt: workout.startedAt,
            lifts: blocks.flatMap(\.self).map { lift($0, athlete: athlete, gym: gym) },
            blocks: blocks.map { block in
                let sets = SupersetOrder.sets(of: block)
                return sets.indices.map { row(at: $0, in: sets, athlete: athlete) }
            }
            .filter { !$0.isEmpty })
        copy.restEndsAt = workout.restEndsAt
        copy.restSeconds = workout.restTotalSeconds
        return copy
    }

    private static func lift(_ exercise: WorkoutExercise, athlete: Athlete?, gym: GymInput) -> WorkoutCopy.Lift {
        let catalog = Catalog.exercise(exercise.exerciseID)
        var lift = WorkoutCopy.Lift(
            id: exercise.id, name: exercise.name, tracking: exercise.tracking,
            loadMode: exercise.loadMode, scale: catalog?.scale ?? .short,
            loadingType: catalog?.loadingType ?? .barbell)
        lift.exerciseID = exercise.exerciseID
        lift.place = exercise.supersetPlace
        lift.rpe = EffortScale.planned(for: athlete) == nil ? nil : exercise.rpeRange
        let own = gym.forLift(catalog)
        var whole = gym
        whole.stacks = nil
        lift.gym = own == whole ? nil : own
        return lift
    }

    private static func row(at index: Int, in sets: [WorkoutSet], athlete: Athlete?) -> WorkoutCopy.Row {
        let set = sets[index]
        let next = sets.indices.contains(index + 1) ? sets[index + 1] : nil
        return WorkoutCopy.Row(
            id: set.id, liftID: set.exercise?.id ?? "", figure: set.input, loggedAt: set.completedAt,
            restSeconds: rest(after: set, before: next, athlete: athlete),
            asksEffort: RestPolicy.asksForRPE(after: set, athlete: athlete))
    }

    /// The rest `RestPolicy` gives once everything before the set is done.
    /// The Watch starts none after the block's last.
    static func rest(after set: WorkoutSet, before next: WorkoutSet?, athlete: Athlete?) -> Int {
        guard let lift = set.exercise else { return 0 }
        if let moveRest = lift.circuitRestSeconds {
            let continues = next.map { SupersetOrder.round(of: $0) == SupersetOrder.round(of: set) } ?? false
            return continues ? moveRest : RestPolicy.fullSeconds(of: lift, athlete: athlete)
        }
        guard athlete?.preferences?.restAutostart ?? true else { return 0 }
        if let next, next.type.isPart { return lift.style?.pauseSeconds ?? 0 }
        if set.type == .warmup { return next?.type == .warmup ? 0 : RestPolicy.warmupSeconds }
        if let next, lift.superset != nil, SupersetOrder.round(of: next) == SupersetOrder.round(of: set) { return 0 }
        return RestPolicy.fullSeconds(of: lift, athlete: athlete)
    }
}

extension WatchWorkout {
    /// Does what the Watch's commands say to the running workout. Commands for
    /// Health and for reporting are the caller's.
    public static func apply(_ commands: [WatchCommand], in context: ModelContext, now: Date = .now) -> [String] {
        let log = WorkoutLog(context: context)
        let athlete = Profile(context: context).current()
        var changed = Set<String>()
        for command in commands {
            guard let workout = log.workout(command.workoutID) else { continue }
            if let lift = apply(command, to: workout, log: log, athlete: athlete), workout.status == .completed {
                changed.insert(lift)
            }
        }
        if let workout = log.activeWorkout(), !commands.isEmpty {
            // A rest that ran out while the phone was away rings for nobody.
            if let ends = workout.restEndsAt, ends <= now { log.endRest(of: workout) }
            RestAlert.follow(workout, athlete: athlete)
            WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
        }
        return changed.sorted()
    }

    /// Finishes the workout as the phone's own Finish does. Nil when it held no working set and is gone.
    public static func finish(_ workoutID: String, at date: Date, in context: ModelContext) -> WorkoutResult? {
        let log = WorkoutLog(context: context)
        guard let workout = log.workout(workoutID), workout.status == .inProgress else { return nil }
        RestAlert.cancel()
        WorkoutActivity.end(workoutID: workoutID)
        return log.finish(workout, at: date)
    }

    /// Returns the lift whose sets changed.
    private static func apply(_ command: WatchCommand, to workout: Workout, log: WorkoutLog, athlete: Athlete?)
        -> String?
    {
        let lift = { (id: String) in workout.exercises.first { $0.id == id } }
        switch command.action {
        case .set(let result):
            guard let exercise = lift(result.liftID) ?? keep(result, in: workout, log: log) else {
                Diagnostics.note("watch set without its lift", area: "watch")
                return nil
            }
            let there = exercise.sets.first { $0.id == result.setID }
            // Done on the Watch while the phone took its row away: it still counts.
            guard let set = there ?? (result.loggedAt == nil ? nil : log.addSet(to: exercise, id: result.setID)),
                !(set.isLogged && set.updatedAt > command.madeAt)
            else { return nil }
            take(result, on: set, log: log, athlete: athlete)
            log.stamp(set, at: command.madeAt)
            return exercise.exerciseID
        case .addSet(let liftID, let setID):
            if let exercise = lift(liftID) { log.addSet(to: exercise, id: setID) }
        case .skip(let liftID):
            if let exercise = lift(liftID) { log.skip(exercise) }
        case .rest(let endsAt, let seconds):
            guard workout.status == .inProgress else { return nil }
            log.endRest(of: workout)
            if let endsAt {
                log.startRest(of: workout, seconds: seconds, now: endsAt.addingTimeInterval(-Double(seconds)))
            }
        case .finish, .recording, .saved, .trouble: break
        }
        return nil
    }

    /// The lift of a set done on the Watch after the phone swapped it away or took it out: the set was really done,
    /// so the lift comes back with that set alone. Nil when nothing was logged.
    private static func keep(_ result: WatchCommand.Result, in workout: Workout, log: WorkoutLog) -> WorkoutExercise? {
        guard result.loggedAt != nil, let exercise = result.exerciseID.flatMap(Catalog.exercise) else { return nil }
        Diagnostics.note("watch set brought its lift back", area: "watch")
        return log.addDone(exercise, ids: (lift: result.liftID, set: result.setID), as: result.figure.type, to: workout)
    }

    private static func take(
        _ result: WatchCommand.Result, on set: WorkoutSet, log: WorkoutLog, athlete: Athlete?
    ) {
        let figure = result.figure
        log.update(set, loadLb: figure.loadLb, reps: figure.reps)
        log.measure(set, durationS: figure.durationS, distanceM: figure.distanceM)
        guard let at = result.loggedAt else {
            log.unlog(set)
            if let workout = set.exercise?.workout { log.endRest(of: workout) }
            return
        }
        if !set.isLogged {
            let running = set.exercise?.workout?.status == .inProgress
            guard running else { return log.log(set, via: .watch, restSeconds: 0, at: at) }
            SetCheck.log(set, via: .watch, with: log, athlete: athlete)
            log.backdate(set, to: at, resting: true)
        }
        if set.rpe != figure.rpe { log.rate(set, rpe: figure.rpe) }
        SetCheck.moveLoads(after: set, with: log)
    }
}
