import DesignSystem
import Store
import Testing
import Training

@testable import Logging

@MainActor
@Suite("A lift's picture")
struct LiftVisualTests {
    private let pounds = WeightUnit.pounds.standardGym
    private let kilograms = WeightUnit.kilograms.standardGym

    private func visual(_ id: String, _ loadLb: Double?) -> LiftVisual {
        LiftVisual(Catalog.exercise(id), loadLb: loadLb, gym: pounds, unit: .pounds)
    }

    private func plates(_ weights: [Double], metric: Bool = false) -> LiftVisual {
        .bar(weights.map { WeightPlate($0, metric: metric) })
    }

    @Test("a straight bar carries the plates for each side")
    func bar() {
        #expect(visual("barbell-bench-press", 185) == plates([45, 25]))
        #expect(visual("barbell-bench-press", 45) == plates([]))
        let metric = LiftVisual(
            Catalog.exercise("barbell-bench-press"), loadLb: WeightUnit.kilograms.toPounds(102.5), gym: kilograms,
            unit: .kilograms)
        #expect(metric == plates([25, 15, 1.25], metric: true))
    }

    @Test("a weight the gym's plates can't make shows the lift, not the wrong plates")
    func unmakeable() {
        #expect(visual("barbell-bench-press", 186) == .scene)
    }

    @Test("dumbbells, kettlebells and stacks carry their own number")
    func gear() {
        for exercise in Catalog.all {
            let visual = LiftVisual(exercise, loadLb: 50, gym: pounds, unit: .pounds)
            switch exercise.equipment.first {
            case "dumbbell": #expect(visual == .weight(.dumbbell, label: "50", share: 0), "\(exercise.id)")
            case "kettlebell": #expect(visual == .weight(.kettlebell, label: "50", share: 0), "\(exercise.id)")
            case "cable": #expect(visual == .weight(.stack, label: "50", share: 0.3125), "\(exercise.id)")
            case "barbell", "machine": break
            default: #expect(visual == .scene, "\(exercise.id)")
            }
        }
    }

    @Test("a lift with no weight yet, or that isn't in the catalog, shows the lifter")
    func scene() {
        #expect(visual("barbell-bench-press", nil) == .scene)
        #expect(LiftVisual(nil, loadLb: 100, gym: pounds, unit: .pounds) == .scene)
    }
}
