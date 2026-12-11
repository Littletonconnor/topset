import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Starting a program day")
struct WorkoutLogProgramTests {
    @Test("each exercise starts with the day's sets, reps and load")
    func startsDay() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let day = ProgramDay(
            dayKey: "push-a", name: "Push A", weekday: .wed,
            prescriptions: [
                Prescription(
                    slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 4, reps: WireRange(min: 6, max: 8),
                    target: .load(lb: 185), rpe: WireRange(min: 8, max: 8))
            ])
        let workout = log.start(day, for: nil)
        #expect(workout.name == "Push A")
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.orderedSets.count == 4)
        #expect(bench.targetLoadLb == 185)
        #expect(bench.repRange == Bounds(min: 6, max: 8))
        #expect(bench.orderedSets.first?.loadLb == 185)
    }

    @Test("this week's changes to the day apply when it starts")
    func appliesThisWeek() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        book.changeThisWeek(
            [.skipExercise(slotKey: "push-a.2"), .changeSets(slotKey: "push-a.1", delta: -1)], day: day, in: program)
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        #expect(workout.orderedExercises.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(workout.orderedExercises.first?.orderedSets.count == 2)
    }
}
