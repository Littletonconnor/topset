import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

/// An AI's change accepted while the workout runs leaves it as the same change would have before Start.
@MainActor
@Suite("Workout log: a change that lands mid-workout")
struct WorkoutLogAdjustTests {
    let programs: ProgramBookTests
    let log: WorkoutLog

    init() throws {
        programs = try ProgramBookTests()
        log = WorkoutLog(context: programs.container.mainContext)
    }

    /// Push A under way with its warm-ups, for a lifter with an account of their own gym.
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

    private func warmUps(_ exercise: WorkoutExercise) -> [Double] {
        exercise.orderedSets.filter { $0.type == .warmup }.compactMap(\.loadLb)
    }

    @Test("a lighter weight brings the warm-ups to come down with it")
    func warmUpsFollow() throws {
        let (program, _, bench) = try running()
        #expect((warmUps(bench).max() ?? 0) > 115)
        try accept([.setLoad(slotKey: "push-a.1", loadLb: 115)], in: program)
        #expect(!warmUps(bench).isEmpty)
        #expect(warmUps(bench).allSatisfy { $0 < 115 })
        #expect(bench.orderedSets.map(\.position) == Array(1...bench.sets.count))
        #expect(bench.orderedSets.last?.type == .working)
    }

    @Test("a warm-up already done stays, and the rest carry on from it")
    func loggedWarmUpStays() throws {
        let (program, _, bench) = try running()
        let first = try #require(bench.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)
        try accept([.setLoad(slotKey: "push-a.1", loadLb: 155)], in: program)
        #expect(first.isLogged)
        #expect(bench.orderedSets.first?.id == first.id)
        #expect(warmUps(bench) == warmUps(bench).sorted())
        #expect(warmUps(bench).allSatisfy { $0 < 155 })
    }

    @Test("a weight for the bench press never lands on the dumbbells swapped in for it")
    func swappedLiftKeepsItsWeight() throws {
        let (program, workout, bench) = try running()
        let dumbbells = try #require(Catalog.exercise("dumbbell-bench-press"))
        let added = try #require(log.swap(bench, for: dumbbells, athlete: nil))
        for set in added.orderedSets { log.update(set, loadLb: 60, reps: 8) }
        try accept([.setLoad(slotKey: "push-a.1", loadLb: 165)], in: program)
        #expect(added.orderedSets.allSatisfy { $0.loadLb == 60 })
        #expect(workout.orderedExercises.first?.id == added.id)
    }

    @Test("a swap with a weight for the new lift gives it that weight")
    func swapThenLoad() throws {
        let (program, workout, _) = try running()
        try accept(
            [
                .swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press"),
                .setLoad(slotKey: "push-a.1", loadLb: 55),
            ], in: program)
        let first = try #require(workout.orderedExercises.first)
        #expect(first.exerciseID == "dumbbell-bench-press")
        #expect(first.orderedSets.filter(\.type.isWork).allSatisfy { $0.loadLb == 55 })
    }

    @Test("the whole day made lighter before a working set counts as a lighter day")
    func lighterDay() throws {
        let (program, workout, bench) = try running()
        try accept([.scaleLoad(slotKey: nil, pct: -20)], in: program)
        #expect(workout.deload)
        #expect(bench.rpeRange.map { $0.max <= 6 } ?? true)
        for exercise in workout.orderedExercises {
            for set in exercise.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        }
        let result = try #require(log.finish(workout))
        #expect(result.deload)
    }

    @Test("a lift already done keeps its weight, and what it earns next")
    func doneLiftStays() throws {
        let (program, workout, bench) = try running()
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        try accept([.scaleLoad(slotKey: nil, pct: -20)], in: program)
        #expect(bench.targetLoadLb == 185)
        #expect(!workout.deload)
    }

    @Test("two changes that take a set each take two sets")
    func fewerTwice() throws {
        let (program, _, bench) = try running()
        try accept(
            [.changeSets(slotKey: nil, delta: -1), .changeSets(slotKey: "push-a.1", delta: -1)], in: program)
        #expect(bench.orderedSets.filter(\.type.isWork).count == 1)
        #expect(bench.plannedSets == 1)
    }

    @Test("a weight made lighter for the day no longer says why the old one was picked")
    func reasonGoes() throws {
        let (program, _, bench) = try running()
        bench.targetReason = "Hit 8, 8, 8. Adding 5."
        bench.percent = 80
        bench.maxLb = 230
        try accept([.scaleLoad(slotKey: "push-a.1", pct: -10)], in: program)
        #expect(bench.targetReason == nil)
        #expect(bench.percent == nil)
        #expect(bench.maxLb == nil)
    }
}
