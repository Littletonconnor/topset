import Contracts
import Foundation
import SwiftData
import Training

/// The max day's own workout: three attempts at each lift, one rep each, and
/// each one picks the next.
extension WorkoutLog {
    /// Starts the attempts, or returns the workout already running.
    public func startMaxDay(_ run: MaxDayRun, at date: Date = .now) -> Workout {
        if let running = activeWorkout() { return running }
        let workout = start(name: String(localized: "Max day"), at: date)
        for (index, lift) in run.testing(defaults).enumerated() {
            guard let exercise = Catalog.exercise(lift.exerciseID) else { continue }
            addAttempts(at: lift, exercise, to: workout, position: index + 1)
        }
        var started = run
        started.workoutID = workout.id
        for index in started.lifts.indices { started.lifts[index].missed = [] }
        started.save(defaults)
        commit(workout, at: date)
        Diagnostics.note("max day started", area: "workout", ["lifts": .int(workout.exercises.count)])
        return workout
    }

    private func addAttempts(
        at lift: MaxDayRun.Lift, _ exercise: CatalogExercise, to workout: Workout, position: Int
    ) {
        let one = Bounds(min: 1, max: 1)
        let own = gymInput.forLift(exercise)
        let loads = lift.attempts().loads.map { Loads.snap($0, loadingType: exercise.loadingType, gym: own) }
        let plan = PrescriptionInput(
            sets: loads.count, reps: one, rpe: nil, target: loads.first.map { .load(lb: $0) } ?? .rpe)
        let entry = WorkoutExercise(
            exercise: exercise, position: position, plan: plan, targetLoadLb: loads.first,
            lastTime: ExerciseStatsQuery.stats(for: exercise.id, in: context)
                .flatMap { exercise.lastTimeText($0.lastSets) })
        entry.restSeconds = MaxDay.restSeconds
        // Tested against a known max: nothing here is a stall, or a weight still being found.
        entry.maxLb = lift.nowLb
        entry.workout = workout
        context.insert(entry)
        for (index, load) in loads.enumerated() {
            insertSet(
                WorkoutSet(position: index + 1, row: .init(type: .working, loadLb: load, reps: 1)), into: entry)
        }
        // A max is never tried cold, whatever Settings says about warm-ups.
        fillWarmUps(entry)
    }

    /// After an attempt made: how many more there were sets the next weight,
    /// and the one after it.
    public func pickNext(after set: WorkoutSet, left: MaxDay.Left) {
        guard set.isLogged, let exercise = set.exercise, let workout = exercise.workout else { return }
        guard let load = nextLoad(after: set, left: left) else { return }
        set.rpe = left.rpe
        let step = LifterMax.round()
        let toCome = exercise.orderedSets.filter { $0.type.isWork && !$0.isLogged }
        toCome.first?.loadLb = load
        if let last = toCome.dropFirst().first {
            let planned = max(last.plannedLoadLb ?? 0, load + step)
            // A hard one brings the last attempt down with it.
            last.loadLb =
                left == .twoOrMore
                ? planned : min(planned, MaxDay.next(after: load, left: .one, planned: nil, step: step))
        }
        commit(workout)
    }

    /// The weight one answer makes the next attempt; nil after the last one.
    public func nextLoad(after set: WorkoutSet, left: MaxDay.Left) -> Double? {
        guard let made = set.loadLb, let exercise = set.exercise, let catalog = Catalog.exercise(exercise.exerciseID),
            let next = exercise.orderedSets.first(where: { $0.type.isWork && !$0.isLogged })
        else { return nil }
        let load = MaxDay.next(after: made, left: left, planned: next.plannedLoadLb, step: LifterMax.round())
        return Loads.snap(load, loadingType: catalog.loadingType, gym: gymInput.forLift(catalog))
    }

    /// An attempt that didn't go up: the same weight again with the attempts
    /// left, after a full rest. Returns what Undo needs.
    @discardableResult
    public func miss(_ set: WorkoutSet, at date: Date = .now) -> MissedAttempt? {
        guard !set.isLogged, let loadLb = set.loadLb, let exercise = set.exercise, let workout = exercise.workout,
            var run = MaxDayRun.read(defaults), run.workoutID == workout.id,
            let index = run.lifts.firstIndex(where: { $0.exerciseID == exercise.exerciseID })
        else { return nil }
        run.lifts[index].missed.append(loadLb)
        run.save(defaults)
        // The attempt is spent: one fewer to come.
        let toCome = exercise.orderedSets.filter { $0.type.isWork && !$0.isLogged }
        let before = toCome.map { $0.loadLb ?? loadLb }
        if let spent = toCome.last { context.delete(spent) }
        for next in toCome.dropLast() { next.loadLb = loadLb }
        if toCome.count > 1 {
            workout.restEndsAt = date.addingTimeInterval(TimeInterval(MaxDay.restSeconds))
            workout.restTotalSeconds = MaxDay.restSeconds
        }
        commit(workout, at: date)
        Diagnostics.note("attempt missed", area: "workout", ["left": .int(toCome.count - 1)])
        return MissedAttempt(exercise: exercise, loads: before)
    }

    /// Takes a miss back: the attempts to come are as they were. A workout finished since has none to come.
    public func undo(_ missed: MissedAttempt) {
        guard !missed.exercise.isGone, let workout = missed.exercise.workout, workout.status == .inProgress,
            var run = MaxDayRun.read(defaults),
            let index = run.lifts.firstIndex(where: { $0.exerciseID == missed.exercise.exerciseID }),
            !run.lifts[index].missed.isEmpty
        else { return }
        run.lifts[index].missed.removeLast()
        run.save(defaults)
        for set in missed.exercise.orderedSets where set.type.isWork && !set.isLogged { context.delete(set) }
        let last = missed.exercise.orderedSets.filter { $0.type == .warmup || $0.isLogged }.map(\.position).max() ?? 0
        for (index, load) in missed.loads.enumerated() {
            insertSet(
                WorkoutSet(position: last + index + 1, row: .init(type: .working, loadLb: load, reps: 1)),
                into: missed.exercise)
        }
        workout.restEndsAt = nil
        commit(workout)
    }

    /// Done with this lift: the attempts left go.
    public func stopAttempts(at exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        for set in exercise.sets where !set.isLogged { context.delete(set) }
        workout.restEndsAt = nil
        commit(workout)
    }
}

/// What Undo needs after an attempt was marked missed.
public struct MissedAttempt {
    let exercise: WorkoutExercise
    /// The weights to come before it.
    let loads: [Double]
}

extension WorkoutLog {
    /// The sets after the heavy rep, at their own weight and reps.
    static func afterHeavyRep(_ rows: [Prefill.Row], reps: Int, loadLb: Double) -> [Prefill.Row] {
        return rows.enumerated().map { index, row in
            guard index > 0 else { return row }
            var after = row
            after.loadLb = loadLb
            after.reps = reps
            return after
        }
    }

    /// A finished workout tells the build-up what it needs: week 5's heavy
    /// rep sets the attempts, and the day's own workout the new maxes.
    func hearMaxDay(_ workout: Workout, at date: Date) {
        // Goes by the day it was lifted: the workout may be finished, or heard of, days later.
        guard var run = MaxDayRun.read(defaults), !run.isDone,
            run.workoutID == workout.id || !run.isOver(at: workout.startedAt)
        else { return }
        let before = run
        for index in run.lifts.indices {
            guard let lift = workout.exercises.first(where: { $0.exerciseID == run.lifts[index].exerciseID }) else {
                continue
            }
            let sets = lift.orderedSets.filter { $0.type.isWork && $0.isLogged }
            if run.workoutID == workout.id {
                run.lifts[index].bestLb = sets.filter { ($0.reps ?? 0) > 0 }.compactMap(\.loadLb).max()
            } else if run.week(on: workout.startedAt) == MaxDay.weeks - 1, lift.percent == MaxDay.heavy(week: 5).single,
                let single = sets.first, single.reps == 1, let loadLb = single.loadLb
            {
                run.lifts[index].shownLb = MaxDay.max(single: loadLb, rpe: single.rpe)
            }
        }
        if run.workoutID == workout.id, run.lifts.contains(where: { $0.bestLb != nil }) {
            run.isDone = true
            keepMaxes(of: run, at: date)
            Diagnostics.note(
                "max day done", area: "workout",
                [
                    "lifts": .int(run.lifts.count { $0.bestLb != nil }),
                    "missed": .int(run.lifts.reduce(0) { $0 + $1.missed.count }),
                ])
        }
        if run != before { run.save(defaults) }
    }

    /// A program that takes percents of these lifts takes them from the new maxes.
    private func keepMaxes(of run: MaxDayRun, at date: Date) {
        let book = ProgramBook(context: context, defaults: defaults)
        guard let program = book.activeProgram(), program.id != run.ownProgramID, let plan = program.current?.plan,
            case let percents = plan.percentLifts
        else { return }
        for lift in run.lifts where percents.contains(lift.exerciseID) {
            // One already kept, before the app was closed on the rest, isn't changed twice.
            guard let best = lift.bestLb, plan.maxLb(of: lift.exerciseID) != best else { continue }
            book.setMax(best, of: lift.exerciseID, in: program, at: date)
        }
    }
}
