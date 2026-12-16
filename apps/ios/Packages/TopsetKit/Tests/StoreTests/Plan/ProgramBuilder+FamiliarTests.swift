import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Build it for me: the lifts you already log")
struct ProgramBuilderFamiliarTests {
    private static let lifts = [
        "hack-squat", "barbell-bench-press", "barbell-row", "lat-pulldown", "dumbbell-lateral-raise",
        "seated-dumbbell-shoulder-press",
    ]

    @Test("the lifts you log are read and the block built off the main actor, inside the budget")
    func planBudget() async throws {
        let limit = try Self.budget("program_for_me")
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let start = Calendar.current.date(byAdding: .day, value: -27, to: .now) ?? .now
        for session in 0..<20 {
            let date = start.addingTimeInterval(Double(session) * 30 * 3_600)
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
        var input = ProgramBuilder.Input(
            goal: .muscle, experience: .intermediate, weekdays: [.mon, .tue, .wed, .fri, .sat], sessionMinutes: 60,
            equipment: Set(GymEquipment.allCases))
        input.focus = [.chest, .sideDelts]
        let plan = try #require(await ProgramBuilder.plan(in: container, input: input, keepLifts: true))
        let ids = plan.days.flatMap(\.prescriptions).map(\.exerciseID)
        #expect(ids.contains("hack-squat"))
        #expect(!ids.contains("back-squat"))
        let fresh = try #require(await ProgramBuilder.plan(in: container, input: input, keepLifts: false))
        #expect(!fresh.days.flatMap(\.prescriptions).map(\.exerciseID).contains("hack-squat"))
        // Measured as the sheet runs it, on a context of its own: the read and the build. One untimed run first,
        // then the fastest of ten, so the shared runner's pauses don't count and a slower build slows every run.
        let context = ModelContext(container)
        let work = { _ = ProgramBuilder.build(withFamiliar: input, keepLifts: true, in: context) }
        work()
        let clock = ContinuousClock()
        let fastest = try #require((0..<10).map { _ in clock.measure(work) }.min())
        #expect(fastest < .milliseconds(limit), "program_for_me took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/Plan/ProgramBuilder+FamiliarTests.swift is eight levels below the root.
        for _ in 0..<8 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
