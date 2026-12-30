import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

/// The app closed right after a finish was saved, before the rest of it was done.
@MainActor
@Suite("Workout log: a finish cut short")
struct WorkoutLogUnheardTests {
    /// Every set lifted, and the workout saved as finished with nothing after the save.
    private func cutShort(_ workout: Workout, at date: Date, in log: WorkoutLog) throws {
        for exercise in workout.orderedExercises {
            for set in exercise.orderedSets { log.log(set, via: .row, restSeconds: 0, at: date) }
        }
        workout.status = .completed
        workout.endedAt = date
        try log.context.save()
    }

    @Test("a max day keeps its maxes the next time the app opens, once")
    func maxDay() throws {
        let plans = try ProgramBookMaxDayTests()
        let log = WorkoutLog(context: plans.container.mainContext, defaults: plans.defaults)
        let (_, run) = try plans.running()
        let workout = log.startMaxDay(run, at: ProgramBookMaxDayTests.day(40))
        try cutShort(workout, at: ProgramBookMaxDayTests.day(40), in: log)
        #expect(MaxDayRun.read(plans.defaults)?.isDone == false)

        log.hearUnheard(at: ProgramBookMaxDayTests.day(43))

        let done = try #require(MaxDayRun.read(plans.defaults))
        #expect(done.isDone)
        #expect(done.lifts.first?.bestLb == 315)
    }

    @Test("a first workout still gives the program its max, once")
    func firstMax() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let log = WorkoutLog(context: container.mainContext)
        let program = book.start(MaxStepsTests.plan(maxLb: nil), startOn: ProgramBookTests.thisMonday)
        let workout = log.start(try #require(program.current?.plan.days.first), for: nil)
        for set in workout.orderedExercises.flatMap(\.orderedSets) { log.update(set, loadLb: 225, reps: 5) }
        try cutShort(workout, at: .now, in: log)
        #expect(program.current?.plan.maxLb(of: "back-squat") == nil)

        log.hearUnheard()

        #expect(program.current?.plan.maxLb(of: "back-squat") == 260)
        let versions = program.versions.count
        log.hearUnheard()
        #expect(program.versions.count == versions)
    }
}
