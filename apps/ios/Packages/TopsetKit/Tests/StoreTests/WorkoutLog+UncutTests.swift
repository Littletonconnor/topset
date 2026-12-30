import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

/// All of it after the day changed: what comes back is what the workout would have had.
@MainActor
@Suite("Workout log: All of it after a change to today")
struct WorkoutLogUncutTests {
    let programs: ProgramBookTests
    let log: WorkoutLog
    let program: Program
    let workout: Workout

    init() throws {
        programs = try ProgramBookTests()
        log = WorkoutLog(context: programs.container.mainContext)
        program = programs.book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        workout = log.start(try #require(program.current?.plan.days.first), for: nil)
    }

    private var bench: [Double?] { workout.orderedExercises.first?.work.map(\.loadLb) ?? [] }
    private var incline: [Double?] { workout.orderedExercises.last?.work.map(\.loadLb) ?? [] }

    /// Down to one lift, with some of its sets gone too.
    private func cut() throws -> WorkoutCut {
        let cut = try #require(log.shorten(workout, to: 5))
        #expect(workout.exercises.count == 1)
        #expect(bench.count < 3)
        return cut
    }

    private func change(_ changes: [AdjustOp]) throws {
        let day = try #require(program.current?.plan.days.first)
        programs.book.changeThisWeek(changes, day: day, in: program)
    }

    @Test("lifts and sets come back at the new weights")
    func newWeights() throws {
        let cut = try cut()
        try change([.setLoad(slotKey: "push-a.1", loadLb: 155), .setLoad(slotKey: "push-a.2", loadLb: 50)])
        log.undo(cut)
        #expect(bench == [155, 155, 155])
        #expect(incline == [50, 50, 50])
        #expect(workout.orderedExercises.map(\.plannedSets) == [3, 3])
    }

    @Test("a lift left out since stays out, and one swapped comes back as the new lift")
    func skippedAndSwapped() throws {
        let cut = try cut()
        try change([
            .swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press"), .skipExercise(slotKey: "push-a.2"),
        ])
        log.undo(cut)
        #expect(workout.orderedExercises.map(\.exerciseID) == ["dumbbell-bench-press"])
        #expect(bench.count == 3)
    }

    @Test("fewer sets since the cut are fewer in the whole workout")
    func fewerSets() throws {
        let cut = try cut()
        try change([.changeSets(slotKey: "push-a.2", delta: -1)])
        log.undo(cut)
        #expect(incline.count == 2)
        #expect(workout.orderedExercises.last?.plannedSets == 2)
    }

    @Test("a change undone since the cut is gone from what comes back")
    func undoneSince() throws {
        try change([.scaleLoad(slotKey: nil, pct: -20)])
        #expect(bench != [185, 185, 185])
        let cut = try cut()
        let entry = try #require(try programs.changes().first { $0.action == .overrideAdded })
        programs.book.undo(entry)
        log.undo(cut)
        #expect(bench == [185, 185, 185])
        #expect(incline == [65, 65, 65])
    }

    @Test("a change made before the cut is on it once")
    func changedBefore() throws {
        try change([.setLoad(slotKey: "push-a.1", loadLb: 155), .changeSets(slotKey: "push-a.2", delta: -1)])
        let cut = try cut()
        log.undo(cut)
        #expect(bench == [155, 155, 155])
        #expect(incline == [65, 65])
    }
}
