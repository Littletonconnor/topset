import Store
import Testing
import Training

@Suite("Warm-up plan")
struct WarmUpPlanTests {
    let gym = WeightUnit.pounds.standardGym

    private func exercise(_ id: String) throws -> CatalogExercise {
        try #require(Catalog.exercise(id))
    }

    @Test("a first barbell lift ramps from the empty bar in plate-loadable steps")
    func barbellRamp() throws {
        let steps = WarmUpPlan.steps(workingLb: 115, exercise: try exercise("overhead-press"), warm: false, gym: gym)
        #expect(steps.map(\.loadLb) == [45, 55, 80, 95])
        #expect(steps.map(\.reps) == [10, 5, 3, 1])
    }

    @Test("a lift after one that worked the same muscles gets one lighter set")
    func warmCompound() throws {
        let incline = try exercise("incline-dumbbell-bench-press")
        let bench = try exercise("barbell-bench-press")
        #expect(WarmUpPlan.isWarm(incline, after: [bench]))
        let steps = WarmUpPlan.steps(workingLb: 50, exercise: incline, warm: true, gym: gym)
        #expect(steps.count == 1)
        #expect(steps.allSatisfy { $0.loadLb < 50 })
    }

    @Test("an isolation lift gets one set, or none once warm; work on the empty bar gets none")
    func few() throws {
        let raise = try exercise("cable-lateral-raise")
        #expect(WarmUpPlan.steps(workingLb: 15, exercise: raise, warm: true, gym: gym).isEmpty)
        #expect(WarmUpPlan.steps(workingLb: 15, exercise: raise, warm: false, gym: gym).count == 1)
        let press = try exercise("overhead-press")
        #expect(WarmUpPlan.steps(workingLb: 45, exercise: press, warm: false, gym: gym).isEmpty)
    }
}
