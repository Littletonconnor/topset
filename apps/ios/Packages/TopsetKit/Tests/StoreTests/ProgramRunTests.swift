import Contracts
import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Program run")
struct ProgramRunTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    func workout(on programID: String?, status: Workout.Status) {
        let workout = Workout(name: "Push A")
        workout.programID = programID
        workout.status = status
        container.mainContext.insert(workout)
    }

    @Test("counts only the program's finished workouts against the plan")
    func counts() throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        workout(on: program.id, status: .completed)
        workout(on: program.id, status: .completed)
        workout(on: program.id, status: .inProgress)
        workout(on: nil, status: .completed)
        let run = ProgramRun.of(program, in: container.mainContext)
        #expect(run.done == 2)
        #expect(run.doneByWeek.count == 8)
        #expect(run.planned == 8)
        #expect(run.weeksRun == 8)
        #expect(run.setsAWeek == 6)
    }

    @Test("each week has the days done in it")
    func weeks() throws {
        let start = ProgramBookTests.thisMonday
        let program = book.start(ProgramBookTests.plan, startOn: start)
        let key = try #require(program.current?.plan.days.first?.dayKey)
        for day in [0, 7, 14, 15] {
            let workout = Workout(name: "Push A", startedAt: start.addingTimeInterval(Double(day) * 86_400 + 36_000))
            workout.programID = program.id
            workout.dayKey = key
            workout.status = .completed
            container.mainContext.insert(workout)
        }
        // The same day done twice in week 3 is still one of its days.
        #expect(ProgramRun.of(program, in: container.mainContext).doneByWeek == [1, 1, 1, 0, 0, 0, 0, 0])
    }
}
