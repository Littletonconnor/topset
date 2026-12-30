import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

/// Undoing a change to today while the workout runs leaves it as it would be without the change.
@MainActor
@Suite("Workout log: a change undone mid-workout")
struct WorkoutLogTakeBackTests {
    let programs: ProgramBookTests
    let log: WorkoutLog

    init() throws {
        programs = try ProgramBookTests()
        log = WorkoutLog(context: programs.container.mainContext)
    }

    /// Push A under way with its warm-ups: bench at 185, then incline dumbbells at 65, three sets each.
    private func running() throws -> (program: Program, workout: Workout, bench: WorkoutExercise) {
        let athlete = Profile(context: programs.container.mainContext).create(name: "Sam", account: .none)
        athlete.preferences?.suggestWarmups = true
        let program = programs.book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let workout = log.start(try #require(program.current?.plan.days.first), for: athlete)
        return (program, workout, try #require(workout.orderedExercises.first))
    }

    private func accept(_ changes: [AdjustOp], in program: Program) throws {
        let adjustment = SessionAdjustment(date: LocalDate.string(for: .now), dayKey: "push-a", changes: changes)
        try programs.book.accept(try programs.proposal(.sessionAdjustment(adjustment), programID: program.id))
    }

    private func undo() throws {
        let entry = try #require(try programs.changes().first { $0.action == .adjustmentAccepted && $0.isUndoable })
        programs.book.undo(entry)
    }

    /// Each lift with the weight of every set, warm-ups and logged ones included.
    private func shape(_ workout: Workout) -> [String] {
        workout.orderedExercises.map { lift in
            "\(lift.exerciseID) \(lift.slotKey ?? "-") \(lift.plannedSets): \(lift.orderedSets.map { $0.loadLb ?? 0 })"
        }
    }

    private func logWork(_ lift: WorkoutExercise, sets: Int = 1) {
        for set in lift.work.filter({ !$0.isLogged }).prefix(sets) { log.log(set, via: .row, restSeconds: 0) }
    }

    @Test(
        "before the first set, every kind of change leaves nothing behind",
        arguments: [
            [.scaleLoad(slotKey: nil, pct: -10)],
            [.setLoad(slotKey: "push-a.1", loadLb: 155)],
            [.changeSets(slotKey: nil, delta: -1)],
            [.changeSets(slotKey: "push-a.2", delta: 2)],
            [.skipExercise(slotKey: "push-a.1")],
            [.skipExercise(slotKey: "push-a.2")],
            [.skipDay],
            [.swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press")],
            [
                .swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press"),
                .setLoad(slotKey: "push-a.1", loadLb: 55), .changeSets(slotKey: "push-a.1", delta: -1),
            ],
        ] as [[AdjustOp]])
    func leavesNothing(changes: [AdjustOp]) throws {
        let (program, workout, _) = try running()
        let before = shape(workout)
        try accept(changes, in: program)
        #expect(shape(workout) != before)
        try undo()
        #expect(shape(workout) == before)
        #expect(workout.orderedExercises.map(\.position) == [1, 2])
        #expect(!workout.deload)
        #expect(workout.orderedExercises.allSatisfy { $0.rpeMax == 8 })
    }

    @Test("a set done at the lighter weight stays, and the ones left go back")
    func loggedStays() throws {
        let (program, _, bench) = try running()
        try accept([.scaleLoad(slotKey: nil, pct: -10)], in: program)
        let lighter = try #require(bench.work.first?.loadLb)
        #expect(lighter < 185)
        logWork(bench)
        try undo()
        #expect(bench.work.map(\.loadLb) == [lighter, 185, 185])
    }

    @Test("a weight the lifter typed since is theirs")
    func typedStays() throws {
        let (program, _, bench) = try running()
        try accept([.scaleLoad(slotKey: nil, pct: -10)], in: program)
        log.update(try #require(bench.work.last), loadLb: 200, reps: 5)
        try undo()
        #expect(bench.work.map(\.loadLb) == [185, 185, 200])
    }

    @Test("a lift skipped after its first set gets the rest of its sets back")
    func skippedHalfway() throws {
        let (program, workout, bench) = try running()
        logWork(bench)
        try accept([.skipExercise(slotKey: "push-a.1")], in: program)
        #expect(bench.work.count == 1)
        try undo()
        #expect(bench.work.map(\.loadLb) == [185, 185, 185])
        #expect(bench.plannedSets == 3)
        #expect(workout.exercises.count == 2)
    }

    @Test("a lift swapped after its first set takes back the sets left")
    func swappedHalfway() throws {
        let (program, workout, bench) = try running()
        logWork(bench)
        try accept([.swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press")], in: program)
        #expect(workout.exercises.count == 3)
        try undo()
        #expect(workout.orderedExercises.map(\.slotKey) == ["push-a.1", "push-a.2"])
        #expect(workout.orderedExercises.first?.id == bench.id)
        #expect(bench.work.map(\.loadLb) == [185, 185, 185])
        #expect(bench.work.count(where: \.isLogged) == 1)
    }

    @Test("a set done on the lift swapped in stays with it")
    func swappedInStays() throws {
        let (program, workout, _) = try running()
        try accept([.swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press")], in: program)
        let dumbbells = try #require(workout.orderedExercises.first)
        logWork(dumbbells)
        try undo()
        #expect(
            workout.orderedExercises.map(\.exerciseID).prefix(2) == ["dumbbell-bench-press", "barbell-bench-press"])
        #expect(workout.orderedExercises.map(\.work.count) == [1, 2, 3])
        #expect(workout.orderedExercises.map(\.slotKey) == [nil, "push-a.1", "push-a.2"])
    }

    @Test("a lift the lifter swapped in themselves keeps its place, and its percent comes off")
    func ownSwap() throws {
        let (program, workout, bench) = try running()
        let dumbbells = try #require(Catalog.exercise("dumbbell-bench-press"))
        let added = try #require(log.swap(bench, for: dumbbells, athlete: nil))
        for set in added.work { (set.loadLb, set.plannedLoadLb) = (60, 60) }
        try accept([.scaleLoad(slotKey: nil, pct: -20)], in: program)
        #expect(added.work.allSatisfy { ($0.loadLb ?? 60) < 60 })
        try undo()
        #expect(workout.orderedExercises.first?.id == added.id)
        #expect(added.work.allSatisfy { $0.loadLb == 60 })
    }
}

extension WorkoutLogTakeBackTests {
    @Test("a change the workout opened with leaves it too")
    func madeBeforeStart() throws {
        let program = programs.book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        try accept([.setLoad(slotKey: "push-a.1", loadLb: 155), .skipExercise(slotKey: "push-a.2")], in: program)
        let workout = log.start(try #require(program.current?.plan.days.first), for: nil)
        #expect(workout.exercises.count == 1)
        try undo()
        #expect(workout.orderedExercises.map(\.work.count) == [3, 3])
        #expect(workout.orderedExercises.first?.work.map(\.loadLb) == [185, 185, 185])
    }

    @Test("a superset split by a skip is a superset again")
    func superset() throws {
        var plan = ProgramBookTests.plan
        for index in plan.days[0].prescriptions.indices { plan.days[0].prescriptions[index].superset = "A" }
        let program = programs.book.start(plan, startOn: ProgramBookTests.thisMonday)
        let workout = log.start(try #require(program.current?.plan.days.first), for: nil)
        try accept([.skipExercise(slotKey: "push-a.2")], in: program)
        #expect(workout.orderedExercises.map(\.superset) == [nil])
        try undo()
        #expect(workout.orderedExercises.map(\.superset) == ["A", "A"])
    }

    @Test("a finished workout is left as it was done")
    func finished() throws {
        let (program, workout, bench) = try running()
        try accept([.scaleLoad(slotKey: nil, pct: -10)], in: program)
        logWork(bench, sets: 3)
        log.finish(workout)
        let done = shape(workout)
        try undo()
        #expect(shape(workout) == done)
    }
}
