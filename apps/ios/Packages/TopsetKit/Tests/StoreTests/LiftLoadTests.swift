import Foundation
import Testing
import Training

@testable import Store

@Suite("A lift's picture")
struct LiftLoadTests {
    private let pounds = WeightUnit.pounds.standardGym
    private let kilograms = WeightUnit.kilograms.standardGym

    private func visual(_ id: String, _ loadLb: Double?) -> LiftLoad {
        LiftLoad(Catalog.exercise(id), loadLb: loadLb, gym: pounds, unit: .pounds)
    }

    @Test("a straight bar carries the plates for each side")
    func bar() {
        #expect(visual("barbell-bench-press", 185) == .bar([45, 25]))
        #expect(visual("barbell-bench-press", 45) == .bar([]))
        let metric = LiftLoad(
            Catalog.exercise("barbell-bench-press"), loadLb: WeightUnit.kilograms.toPounds(102.5), gym: kilograms,
            unit: .kilograms)
        #expect(metric == .bar([25, 15, 1.25]))
    }

    @Test("a weight the gym's plates can't make shows the lift, not the wrong plates")
    func unmakeable() {
        #expect(visual("barbell-bench-press", 186) == .lifter)
    }

    @Test("dumbbells, kettlebells and stacks carry their own number")
    func gear() {
        for exercise in Catalog.all {
            let visual = LiftLoad(exercise, loadLb: 50, gym: pounds, unit: .pounds)
            switch exercise.equipment.first {
            case "dumbbell": #expect(visual == .dumbbell("50"), "\(exercise.id)")
            case "kettlebell": #expect(visual == .kettlebell("50"), "\(exercise.id)")
            case "cable": #expect(visual == .stack("50", share: 0.3125), "\(exercise.id)")
            case "barbell", "machine": break
            default: #expect(visual == .lifter, "\(exercise.id)")
            }
        }
    }

    @Test("a lift with no weight yet, or that isn't in the catalog, shows the lifter")
    func scene() {
        #expect(visual("barbell-bench-press", nil) == .lifter)
        #expect(LiftLoad(nil, loadLb: 100, gym: pounds, unit: .pounds) == .lifter)
    }

    @Test("a list's bars leave out every lift without one")
    func bars() async {
        let loads = ["barbell-bench-press": 185.0, "pull-up": 25, "barbell-row": 186]
        #expect(await LiftLoad.bars(loads, gym: pounds) == ["barbell-bench-press": [45, 25]])
    }

    @Test("the plates are worked out within their budget")
    func budget() throws {
        let clock = ContinuousClock()
        let times = (0..<10).map { _ in
            clock.measure { _ = visual("barbell-bench-press", 585) }
        }
        // The fastest: the shared runner pausing the test only adds to a run.
        let fastest = try #require(times.min())
        let limit = try Self.limit("lift_picture")
        #expect(fastest < .milliseconds(limit), "lift_picture took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func limit(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/LiftLoadTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
