import Contracts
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
        var watch = Stopwatch()
        // Everything is read before the first row is deleted.
        let reading = readingOnce()
        let earlier = reading.readAhead(finishing: workout)
        let readMs = watch.lap()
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
        let loading = reading.loadingSettings(before: workout.startedAt)
        for exercise in done {
            let outcome = reading.progress(
                exercise, in: workout, loading: loading, earlier: earlier[exercise.exerciseID])
            if let best = outcome.best {
                bests.append(
                    .init(
                        exerciseID: exercise.exerciseID, name: exercise.name, best: best,
                        previousLb: outcome.previousBestLb))
            }
            nextTimes.append(outcome.next)
        }
        let figures = WorkoutQuery.figures(of: workout)
        let writeMs = watch.lap()
        commit(workout, at: date)
        let saveMs = watch.lap()
        hearMaxDay(workout, at: date)
        nextTimes = percentNextTimes(nextTimes, after: workout, at: date)
        followStillRunning(from: nil)
        Diagnostics.timing(
            "workout finished", area: "workout", watch.wait(budget: Budget.hang),
            [
                "exercises": .int(done.count), "bests": .int(bests.count),
                "minutes": .int(Int(date.timeIntervalSince(workout.startedAt) / 60)),
                "read_ms": .double(readMs), "write_ms": .double(writeMs), "save_ms": .double(saveMs),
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
        routes.remove(workoutID: workout.id, defaults: defaults)
        context.delete(workout)
        save()
        followStillRunning(from: nil)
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

    /// Reads what finishing a workout asks for, and returns each logged
    /// lift's sessions before it, as many as the progression rule reads.
    private func readAhead(finishing workout: Workout) -> [String: [WorkoutExercise]] {
        let lifts = Set(workout.exercises.filter { $0.sets.contains(where: \.isLogged) }.map(\.exerciseID))
        guard !lifts.isEmpty else { return [:] }
        var earlier: [String: [WorkoutExercise]] = [:]
        for id in lifts {
            let sessions = ExerciseStatsQuery.exposures(
                of: id, before: workout.startedAt, in: context, limit: Self.progressionHistory)
            earlier[id] = sessions
            firstReads?.keep(sessions.prefix(ExerciseStatsQuery.recentSessions).map(\.exposure), of: id)
        }
        readAhead(of: lifts, calibrating: { _, _ in true }, before: workout.startedAt)
        _ = ratingOffset(before: workout.startedAt)
        return earlier
    }

    func loadingSettings(before date: Date) -> LoadingSettings {
        let nearFailure = firstReads?.nearFailure { nearFailureSessions() } ?? nearFailureSessions()
        return LoadingSettings(athlete: lifter, nearFailure: nearFailure, offset: ratingOffset(before: date))
    }

    /// Runs the progression rule for one exercise and updates its stats.
    /// Pass `earlier` when its sessions before this workout are already read. A HIIT workout's move changes no
    /// figures: next time starts from what it did today.
    func progress(
        _ exercise: WorkoutExercise, in workout: Workout, loading: LoadingSettings, earlier: [WorkoutExercise]? = nil
    ) -> (
        best: PersonalBest?, previousBestLb: Double?, next: WorkoutResult.NextTime
    ) {
        if exercise.isCircuit { return (nil, nil, .again(exercise)) }
        let logged = exercise.orderedSets.filter(\.isLogged).counted
        let catalog = Catalog.exercise(exercise.exerciseID)
        let traits =
            catalog?.traits ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let stats = statsRow(for: exercise, in: workout)
        let sessions =
            earlier
            ?? ExerciseStatsQuery.exposures(
                of: exercise.exerciseID, before: workout.startedAt, in: context, limit: Self.progressionHistory)
        let earlier = sessions.map(\.exposure)
        let today = Exposure(localDate: workout.localDate, sets: logged, deload: workout.deload)
        let history = (exercise.isJudged ? [today] : []) + sessions.filter(\.isJudged).map(\.exposure)
        stats.stack = Self.stack(
            of: catalog, sessions: [logged] + sessions.map { $0.exposure.sets }, gym: loading.gym)
        let calibration = calibrationState(
            of: exercise, nearFailure: loading.nearFailure, own: earlier, offset: loading.offset)
        let input = loading.paced(
            NextTargetInput(
                rule: loading.rule,
                prescription: Self.plan(of: exercise),
                loadingType: traits.loadingType,
                tracking: traits.tracking,
                history: history,
                currentLoadLb: exercise.targetLoadLb,
                gym: catalog.map { loading.gym.forLift($0.kit, stack: stats.stack) } ?? loading.gym,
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
        var next = WorkoutResult.NextTime(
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
            linear: input.linear,
            climb: stats.nextClimb
        )
        next.previousBestLb = previousBestLb
        return (best, previousBestLb, next)
    }

    /// The steps of the lift's stack, from its working sets, newest session first; nil on a bar or dumbbells.
    static func stack(of exercise: CatalogExercise?, sessions: [[SetInput]], gym: GymInput) -> WeightStack? {
        guard let exercise, exercise.kit.hasStack else { return nil }
        return WeightStack.read(sessions.map { $0.filter(\.type.isWork).compactMap(\.loadLb) }, gym: gym)
    }

    /// The lift's plan, as the progression rule reads it: one done set by set goes by its heaviest.
    private static func plan(of exercise: WorkoutExercise) -> PrescriptionInput {
        PrescriptionInput(
            sets: exercise.plannedSets, reps: exercise.repRange, rpe: exercise.rpeRange, target: exercise.target,
            scheme: exercise.scheme == .topBackoff || exercise.isSetBySet ? .topBackoff : .straight)
    }

    /// The lift's stats row, made on its first workout.
    private func statsRow(for exercise: WorkoutExercise, in workout: Workout) -> ExerciseStats {
        if let stats = self.stats(of: exercise.exerciseID) { return stats }
        let created = ExerciseStats(
            exerciseID: exercise.exerciseID, name: exercise.name, performedAt: workout.startedAt)
        context.insert(created)
        firstReads?.keep([exercise.exerciseID: created], for: [exercise.exerciseID])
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
