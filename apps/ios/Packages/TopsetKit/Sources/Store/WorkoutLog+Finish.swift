import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Finishes a workout: drops rows that were never logged, works out each
    /// exercise's next target and bests, and returns what the summary shows.
    /// A workout with no working set logged (nothing, or only warm-ups) is
    /// discarded instead, and returns nil, so it never counts as a day trained.
    @discardableResult
    public func finish(_ workout: Workout, at date: Date = .now) -> WorkoutResult? {
        let watch = Stopwatch()
        let skipped = workout.exercises.count { !$0.sets.contains(where: \.isLogged) }
        for exercise in workout.exercises {
            for set in exercise.sets where !set.isLogged { context.delete(set) }
            if !exercise.sets.contains(where: \.isLogged) { context.delete(exercise) }
        }
        let done = workout.orderedExercises.filter { $0.sets.contains(where: \.isLogged) }
        guard !done.isEmpty, Self.hasWorkingSet(in: workout) else {
            discard(workout)
            Diagnostics.note("workout discarded", area: "workout")
            return nil
        }
        workout.status = .completed
        workout.endedAt = Self.end(of: done, finishedAt: date)
        workout.restEndsAt = nil
        var bests: [WorkoutResult.Best] = []
        var nextTimes: [WorkoutResult.NextTime] = []
        let athlete = Profile(context: context).current()
        let loading = LoadingSettings(
            athlete: athlete, nearFailure: nearFailureSessions(), offset: ratingOffset(before: workout.startedAt))
        // The lifts' first guesses come from the same few lifts, each read once.
        let reading = readingOnce()
        for exercise in done {
            let outcome = reading.progress(exercise, in: workout, loading: loading)
            if let best = outcome.best {
                bests.append(
                    .init(
                        exerciseID: exercise.exerciseID, name: exercise.name, best: best,
                        previousLb: outcome.previousBestLb))
            }
            nextTimes.append(outcome.next)
        }
        let figures = WorkoutQuery.figures(of: workout)
        commit(workout, at: date)
        hearMaxDay(workout, at: date)
        nextTimes = percentNextTimes(nextTimes, after: workout, at: date)
        followStillRunning(from: nil)
        Diagnostics.timing(
            "workout finished", area: "workout", watch.wait(budget: Budget.hang),
            [
                "exercises": .int(done.count), "bests": .int(bests.count),
                "minutes": .int(Int(date.timeIntervalSince(workout.startedAt) / 60)),
            ])
        return WorkoutResult(
            workoutID: workout.id,
            name: workout.name,
            startedAt: workout.startedAt,
            figures: figures,
            bests: bests,
            nextTimes: nextTimes,
            earlyDeload: earlyDeload(at: date),
            deload: workout.deload,
            skippedLifts: skipped,
            daysAway: daysAway(before: workout)
        )
    }

    /// Throws away a workout. One already sent to the server is deleted there too.
    public func discard(_ workout: Workout) {
        workout.status = .discarded
        workout.restEndsAt = nil
        Outbox.enqueue(.deleteSession, recordID: workout.id, in: context)
        routes.remove(workoutID: workout.id)
        context.delete(workout)
        save()
        followStillRunning(from: nil)
    }

    /// When a workout ended: at Finish, or with its last set when the lifter
    /// forgot to finish and came back hours later, so a night isn't training.
    private static func end(of lifts: [WorkoutExercise], finishedAt date: Date) -> Date {
        guard let last = lifts.flatMap(\.sets).compactMap(\.completedAt).max(),
            date.timeIntervalSince(last) > AppNotifications.stillRunningAfter
        else { return date }
        return last
    }

    /// Moves "Upper B is still running" to hours after the latest set, or
    /// takes it back with nil.
    func followStillRunning(_ workout: Workout? = nil, from date: Date?) {
        let athlete = Profile(context: context).current()
        // A practice workout says nothing, and leaves the real one's reminder as it is.
        guard athlete?.isPracticing != true else { return }
        let enabled = athlete?.preferences?.notifyStillRunning ?? true
        let next = workout?.orderedExercises.first { $0.sets.contains(where: \.isToDo) }
        let message = workout.map { AppNotifications.stillRunning(workout: $0.name, next: next?.name) }
        AppNotifications.followWorkout(message, lastActivity: date, enabled: enabled, now: date ?? .now)
    }

    /// Deletes a finished workout from History. Returns its lifts, whose
    /// figures still count it until `refigure(_:)`.
    @discardableResult
    public func delete(_ workout: Workout) -> Set<String> {
        let lifts = Set(workout.exercises.map(\.exerciseID))
        // Its recording is still in Apple Health, and stays there.
        if let run = RunQuery.run(workout.id, in: context), let seconds = run.seconds {
            SettledCardio.add(run.startedAt, seconds: seconds)
        }
        discard(workout)
        return lifts
    }

    /// Sessions of a lift the progression rule reads: enough for a third
    /// stall (three runs of 3, each against the 6 sessions before it).
    static let progressionHistory = 15

    /// Runs the progression rule for one exercise and updates its stats.
    /// Pass `earlier` when its sessions before this workout are already read.
    func progress(
        _ exercise: WorkoutExercise, in workout: Workout, loading: LoadingSettings, earlier: [WorkoutExercise]? = nil
    ) -> (
        best: PersonalBest?, previousBestLb: Double?, next: WorkoutResult.NextTime
    ) {
        let logged = exercise.orderedSets.filter(\.isLogged).map(\.input)
        let catalog = Catalog.exercise(exercise.exerciseID)
        let traits =
            catalog?.traits ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let stats = statsRow(for: exercise, in: workout)
        let sessions =
            earlier
            ?? ExerciseStatsQuery.exposures(
                of: exercise.exerciseID, before: workout.startedAt, in: context, limit: Self.progressionHistory)
        let earlier = sessions.map(\.exposure)
        let history = [Exposure(localDate: workout.localDate, sets: logged, deload: workout.deload)] + earlier
        let calibration = calibrationState(
            of: exercise, nearFailure: loading.nearFailure, own: earlier, offset: loading.offset)
        let input = loading.paced(
            NextTargetInput(
                rule: loading.rule,
                prescription: PrescriptionInput(
                    sets: exercise.plannedSets,
                    reps: exercise.repRange,
                    rpe: exercise.rpeRange,
                    target: exercise.target
                ),
                loadingType: traits.loadingType,
                tracking: traits.tracking,
                history: history,
                currentLoadLb: exercise.targetLoadLb,
                gym: loading.gym,
                steps: loading.steps,
                calibrationState: calibration,
                linear: loading.linear(traits.loadingType, compound: catalog?.mechanic == .compound),
                distanceUnit: catalog?.distanceUnit,
                ratingOffset: loading.offset?.applied ?? 0
            ), mechanic: catalog?.mechanic)
        let target = nextTarget(input)
        stats.apply(target, sets: exercise.plannedSets)
        // Percents go lighter on purpose, so an easier week isn't a stall.
        stats.stalledAt = exercise.maxLb == nil && stallCount(input) > 0 ? workout.startedAt : nil
        let previousBestLb = stats.bestE1RMLb
        let best = PersonalBest.find(sets: logged, traits: traits, previousBestLb: previousBestLb)
        recordBest(logged, traits: traits, on: stats, at: workout.startedAt)
        stats.name = exercise.name
        let lastTime = Self.moveOn(stats, to: logged, at: workout.startedAt)
        let next = WorkoutResult.NextTime(
            exerciseID: exercise.exerciseID,
            name: exercise.name,
            loadLb: target.loadLb,
            reps: target.reps,
            because: target.because,
            decision: target.decision,
            sets: logged.filter { $0.type.isWork },
            addedLoad: exercise.loadMode == .added,
            calibration: input.calibrationState,
            measure: MeasureRange(target),
            columns: exercise.columns,
            lastTime: lastTime,
            plannedSets: exercise.plannedSets,
            rpe: exercise.rpeRange,
            linear: input.linear
        )
        return (best, previousBestLb, next)
    }

    /// The lift's stats row, made on its first workout.
    private func statsRow(for exercise: WorkoutExercise, in workout: Workout) -> ExerciseStats {
        if let stats = ExerciseStatsQuery.stats(for: exercise.exerciseID, in: context) { return stats }
        let created = ExerciseStats(
            exerciseID: exercise.exerciseID, name: exercise.name, performedAt: workout.startedAt)
        context.insert(created)
        return created
    }

    /// Makes today's working sets the lift's last time; returns the ones they replace.
    static func moveOn(_ stats: ExerciseStats, to logged: [SetInput], at date: Date) -> [SetInput] {
        let before = stats.lastSets
        stats.lastSets = logged.filter { $0.type.isWork }
        stats.lastPerformedAt = date
        return before
    }

    /// Keeps the exercise's best e1RM current, including the very first one.
    func recordBest(_ sets: [SetInput], traits: ExerciseTraits, on stats: ExerciseStats, at date: Date) {
        guard let top = E1RM.best(sets, tracking: traits.tracking, loadingType: traits.loadingType) else { return }
        guard top.e1rmLb > (stats.bestE1RMLb ?? 0) else { return }
        stats.bestE1RMLb = top.e1rmLb
        stats.setBest(sets[top.setIndex])
        stats.bestAt = date
    }
}

/// The lifter's settings the progression math runs with: their rule for
/// workouts outside a program, their default gym and their weight steps.
struct LoadingSettings {
    var rule: ProgressionRule
    var gym: GymInput
    var steps: LoadSteps
    /// Recent workouts with a near-failure set, read once for every lift.
    var nearFailure: Int
    /// The lifter's experience, which puts a new lifter's barbell compounds on linear progression.
    var experience: String?
    /// The lifter's rating offset before this workout, read once for every lift.
    var offset: RatingOffset?

    init(athlete: Athlete?, nearFailure: Int, offset: RatingOffset? = nil) {
        rule = athlete?.preferences?.progressionRule ?? .double()
        gym = athlete?.defaultGym?.input ?? .standard
        steps = athlete?.preferences?.steps ?? .standard
        self.nearFailure = nearFailure
        experience = athlete?.experience.rawValue
        self.offset = offset
    }

    /// The input with its lift's own pace, read against the lifter's experience (intermediate when unset).
    func paced(_ input: NextTargetInput, mechanic: Mechanic?) -> NextTargetInput {
        var paced = input
        let level = experience.flatMap(Experience.init(rawValue:)) ?? .intermediate
        paced.pacePctPerWeek = input.historyPace(experience: level, mechanic: mechanic ?? .compound)
        return paced
    }

    /// Whether this lifter's lift progresses linearly.
    func linear(_ loadingType: LoadingType, compound: Bool) -> Bool {
        linearFor(experience: experience, loadingType: loadingType, compound: compound)
    }
}
