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

    @Test("a weight the gym's plates can't make is a pile with its number, not the wrong plates on the bar")
    func unmakeable() {
        #expect(visual("barbell-bench-press", 186) == .plates([45, 45, 45, 45, 5], label: "186"))
    }

    @Test("anything else with a weight is the plates that weigh as much")
    func pile() {
        #expect(visual("plate-loaded-chest-press", 230) == .plates([45, 45, 45, 45, 45, 5], label: "230"))
        #expect(visual("ez-bar-curl", 65) == .plates([45, 10, 10], label: "65"))
        #expect(visual("pull-up", 25) == .plates([25], label: "25"))
        let metric = LiftLoad(
            Catalog.exercise("smith-machine-squat"), loadLb: WeightUnit.kilograms.toPounds(62.5), gym: kilograms,
            unit: .kilograms)
        #expect(metric == .plates([25, 25, 10, 2.5], label: "62.5"))
    }

    @Test("every lift with a weight on it shows that weight")
    func everyLift() {
        for exercise in Catalog.all {
            #expect(LiftLoad(exercise, loadLb: 95, gym: pounds, unit: .pounds) != .lifter, "\(exercise.id)")
        }
    }

    @Test("before it has a weight, a lift shows what it is loaded on")
    func empty() {
        #expect(LiftLoad.empty(Catalog.exercise("back-squat")) == .bar([]))
        #expect(LiftLoad.empty(Catalog.exercise("lat-pulldown")) == .stack("", share: 0))
        #expect(LiftLoad.empty(Catalog.exercise("plate-loaded-chest-press")) == .plates([], label: ""))
        #expect(LiftLoad.empty(Catalog.exercise("push-up")) == .lifter)
        #expect(LiftLoad.empty(Catalog.exercise("wall-sit")) == .lifter)
        for none in [nil, 0.0] {
            let squat = LiftLoad.forSet(Catalog.exercise("back-squat"), loadLb: none, gym: pounds, unit: .pounds)
            #expect(squat == .bar([]), "a set with no weight is the empty bar")
        }
    }

    @Test("dumbbells, kettlebells, balls and stacks carry their own number")
    func gear() {
        for exercise in Catalog.all {
            let visual = LiftLoad(exercise, loadLb: 50, gym: pounds, unit: .pounds)
            switch exercise.equipment.first {
            case "dumbbell": #expect(visual == .dumbbell("50"), "\(exercise.id)")
            case "kettlebell": #expect(visual == .kettlebell("50"), "\(exercise.id)")
            case "cable": #expect(visual == .stack("50", share: 0.3125), "\(exercise.id)")
            case "medicine_ball", "slam_ball", "atlas_stone": #expect(visual == .ball("50"), "\(exercise.id)")
            case "barbell", "machine": break
            default: #expect(visual == .plates([45, 5], label: "50"), "\(exercise.id)")
            }
        }
    }

    @Test("a lift with no weight yet, or that isn't in the catalog, shows the lifter")
    func scene() {
        #expect(visual("barbell-bench-press", nil) == .lifter)
        #expect(LiftLoad(nil, loadLb: 100, gym: pounds, unit: .pounds) == .lifter)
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
