import Contracts
import Foundation
import SwiftData
import Training

/// HIIT workouts: moves done one after another in rounds, each for a time or for reps, with or without a weight.
/// One is an ordinary workout whose lifts share a superset letter and carry a rest between moves.
extension WorkoutLog {
    /// Starts the workout the lifter typed, or nil with no moves or with another workout running.
    @discardableResult
    public func start(_ plan: HIITPlan, at date: Date = .now) -> Workout? {
        let watch = Stopwatch()
        guard !plan.moves.isEmpty, activeWorkout() == nil else { return nil }
        let workout = start(name: "HIIT", at: date)
        let rests = CircuitRecord(moveRestS: plan.moveRest, roundRestS: plan.roundRest)
        for move in plan.moves {
            let entry = enter(move, rounds: plan.rounds, rests: rests, in: workout)
            entry.superset = plan.moves.count > 1 ? SupersetOrder.letters.first : nil
        }
        commit(workout, at: date)
        Diagnostics.timing(
            "hiit started", area: "workout", watch.wait(budget: Budget.openWorkout),
            [
                "moves": .int(plan.moves.count), "rounds": .int(plan.rounds),
                "timed": .int(plan.moves.count { if case .seconds = $0.amount { true } else { false } }),
            ])
        return workout
    }

    /// One more move at the end of each round still to do.
    @discardableResult
    public func add(_ move: HIITMove, to workout: Workout) -> WorkoutExercise {
        let circuit = workout.orderedExercises.filter(\.isCircuit)
        let left =
            circuit.map { lift in lift.sets.count { !$0.isLogged && $0.type.isWork } }.max() ?? HIITPlan.usualRounds
        let rests =
            circuit.first?.circuit
            ?? CircuitRecord(moveRestS: HIITPlan.usualMoveRest, roundRestS: HIITPlan.usualRoundRest)
        let entry = enter(move, rounds: max(1, left), rests: rests, in: workout)
        if let first = circuit.first {
            let letter = first.superset ?? Self.nextLetter(in: workout)
            for lift in circuit { lift.superset = letter }
            entry.superset = letter
        }
        tidySupersets(workout.orderedExercises)
        commit(workout)
        Diagnostics.note("hiit move added", area: "workout", ["moves": .int(circuit.count + 1)])
        return entry
    }

    /// The move as a lift at the end of the workout, a set of it for every round.
    func enter(_ move: HIITMove, rounds: Int, rests: CircuitRecord, in workout: Workout) -> WorkoutExercise {
        let exercise =
            Catalog.exercise(move.exerciseID)
            ?? CatalogExercise(
                id: move.exerciseID, name: move.name, loadingType: .bodyweight, mechanic: .compound,
                laterality: .bilateral, tracking: .reps)
        var seconds: Double?
        var reps: Int?
        switch move.amount {
        case .seconds(let value): seconds = Double(value)
        case .reps(let value): reps = value
        }
        let plan = PrescriptionInput(
            sets: rounds, reps: reps.map { Bounds(min: Double($0), max: Double($0)) }, rpe: nil,
            target: move.loadLb.map { .load(lb: $0) } ?? .rpe)
        let entry = WorkoutExercise(
            exercise: exercise, position: (workout.exercises.map(\.position).max() ?? 0) + 1, plan: plan,
            targetLoadLb: move.loadLb, lastTime: nil)
        entry.measure = seconds.map { MeasureRange(seconds: Bounds(min: $0, max: $0)) }
        entry.note = move.note
        entry.circuit = rests
        entry.workout = workout
        context.insert(entry)
        let row = Prefill.Row(type: .working, loadLb: move.loadLb, reps: reps, durationS: seconds)
        for round in 1...max(1, rounds) { insertSet(WorkoutSet(position: round, row: row), into: entry) }
        return entry
    }

    /// Swap in a HIIT workout: the other move takes the time or reps, and starts with no weight, since the old
    /// one's says nothing about it. Nil on any other lift.
    func addToRounds(_ replacement: CatalogExercise, sets: Int, from old: WorkoutExercise) -> WorkoutExercise? {
        guard let rests = old.circuit, let workout = old.workout else { return nil }
        var move = RecentHIIT.last(of: replacement.id, in: context) ?? HIITMove(replacement)
        let seconds = old.secondsMin.map { HIITMove.Amount.seconds(Int($0)) }
        if replacement.tracking.canGoForTime || seconds != nil {
            move.amount = seconds ?? old.repsMin.map { .reps(Int($0)) } ?? move.amount
        }
        return enter(move, rounds: sets, rests: rests, in: workout)
    }
}

extension WorkoutResult.NextTime {
    /// A HIIT workout's move: the same again next time.
    static func again(_ exercise: WorkoutExercise) -> Self {
        let sets = exercise.orderedSets.filter { $0.isLogged && $0.type.isWork }
        return Self(
            exerciseID: exercise.exerciseID, name: exercise.name,
            loadLb: sets.compactMap(\.loadLb).max(), reps: exercise.repRange,
            because: String(localized: "If the last round felt easy, go heavier or longer next time."), decision: .hold,
            sets: sets.map(\.input), addedLoad: exercise.loadMode == .added, measure: exercise.measure,
            columns: exercise.columns)
    }
}
