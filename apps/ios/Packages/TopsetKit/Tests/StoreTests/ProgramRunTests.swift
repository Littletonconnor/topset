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

    @Test("the workouts said are the plates drawn, and never more than were planned")
    func said() {
        let run = ProgramRun(done: 9, planned: 8, weeksRun: 8, setsAWeek: 6)
        #expect(run.done(byWeek: [1, 1, 1, 0, 0, 0, 0, 0]) == 3)
        // Until the plates are read.
        #expect(run.done(byWeek: nil) == 8)
        #expect(run.done(byWeek: []) == 8)
    }

    @Test("each week has the days done in it")
    func weeks() async throws {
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
        try container.mainContext.save()
        #expect(await ProgramRun.doneByWeek(in: container)[program.id] == [1, 1, 1, 0, 0, 0, 0, 0])
    }

    @Test("All programs reads every program's weeks inside its budget with years of history")
    func budget() async throws {
        let start = ProgramBookTests.thisMonday
        var last = ""
        for _ in 0..<12 {
            let program = book.start(ProgramBookTests.plan, startOn: start)
            let key = try #require(program.current?.plan.days.first?.dayKey)
            for index in 0..<48 {
                let workout = Workout(name: "Push A", startedAt: start.addingTimeInterval(Double(index) * 86_400))
                workout.programID = program.id
                workout.dayKey = key
                workout.status = .completed
                container.mainContext.insert(workout)
            }
            last = program.id
        }
        try container.mainContext.save()
        // One untimed read first: the process's first SwiftData fetch is a launch cost.
        #expect(await ProgramRun.doneByWeek(in: container)[last] == [1, 1, 1, 1, 1, 1, 1, 0])
        var times: [Duration] = []
        for _ in 0..<20 {
            let clock = ContinuousClock()
            let began = clock.now
            _ = await ProgramRun.doneByWeek(in: container)
            times.append(clock.now - began)
        }
        // The fastest: the shared runner pausing the test only adds to a run; slower work slows them all.
        let fastest = try #require(times.min())
        let limit = try Self.limit("all_programs")
        #expect(fastest < .milliseconds(limit), "all_programs took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func limit(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ProgramRunTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
