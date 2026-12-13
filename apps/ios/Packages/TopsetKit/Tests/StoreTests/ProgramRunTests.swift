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
        #expect(run.planned == 8)
        #expect(run.weeksRun == 8)
        #expect(run.setsAWeek == 6)
    }
}
