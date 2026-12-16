import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Program from history: workouts")
struct ProgramFromHistoryWorkoutsTests {
    private static let lifts = [
        "back-squat", "barbell-bench-press", "barbell-row", "lat-pulldown", "dumbbell-lateral-raise", "overhead-press",
    ]

    @Test("forty logged workouts of six lifts read and build inside the budget")
    func planBudget() async throws {
        let limit = try Self.budget("program_from_history")
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let start = Calendar.current.date(byAdding: .day, value: -27, to: .now) ?? .now
        for session in 0..<40 {
            let date = start.addingTimeInterval(Double(session) * 15 * 3_600)
            let workout = log.start(name: "Full body", at: date)
            for id in Self.lifts {
                let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
                for set in entry.orderedSets {
                    log.update(set, loadLb: 135, reps: 8)
                    log.log(set, via: .row, restSeconds: 90, at: date)
                }
            }
            _ = log.finish(workout, at: date)
        }
        try container.mainContext.save()
        let plan = await ProgramFromHistory.plan(in: container, goal: .general, experience: .intermediate)
        #expect(plan != nil)
        // Measured as the sheet runs it, on a context of its own: the read and the build. One untimed run first,
        // then the fastest of ten, so the shared runner's pauses don't count and a slower build slows every run.
        let context = ModelContext(container)
        let work = {
            _ = ProgramFromHistory.build(
                ProgramFromHistory.sessions(in: context), goal: .general, experience: .intermediate)
        }
        work()
        let clock = ContinuousClock()
        let fastest = try #require((0..<10).map { _ in clock.measure(work) }.min())
        #expect(fastest < .milliseconds(limit), "program_from_history took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/Plan/ProgramFromHistory+WorkoutsTests.swift is eight levels below the root.
        for _ in 0..<8 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
