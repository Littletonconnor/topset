import Store
import Testing
import Training

@Suite("Warm-up plan")
struct WarmUpPlanTests {
    let gym = WeightUnit.pounds.standardGym

    private func exercise(_ id: String) throws -> CatalogExercise {
        try #require(Catalog.exercise(id))
    }

    private func sets(_ id: String, _ load: Double, _ reps: Int, warm: Bool = false) throws -> [String] {
        let work = WarmUpPlan.Work(loadLb: load, reps: reps, warm: warm, calibrating: false)
        return WarmUpPlan.steps(try exercise(id), before: work, gym: gym).map { "\(Int($0.loadLb)) × \($0.reps)" }
    }

    @Test("a strength set ramps from the empty bar")
    func squat() throws {
        #expect(try sets("back-squat", 225, 5) == ["45 × 10", "90 × 5", "135 × 4", "180 × 3"])
    }

    @Test("a set of ten gets two sets")
    func bench() throws {
        #expect(try sets("barbell-bench-press", 135, 10) == ["65 × 8", "100 × 4"])
    }

    @Test("a deadlift from the floor starts at 135, read from the catalog's movement")
    func deadlift() throws {
        #expect(try exercise("deadlift").movementPattern == "hinge")
        #expect(try sets("deadlift", 315, 3) == ["135 × 5", "185 × 4", "250 × 3", "280 × 1"])
    }

    @Test("a lift is warm only once earlier lifts worked all its main muscle groups")
    func warm() throws {
        let bench = try exercise("barbell-bench-press")
        #expect(WarmUpPlan.isWarm(try exercise("incline-dumbbell-bench-press"), after: [bench]))
        #expect(!WarmUpPlan.isWarm(try exercise("deadlift"), after: [try exercise("back-squat")]))
        #expect(!WarmUpPlan.isWarm(bench, after: []))
    }

    @Test("a warm isolation gets none, unless the lift is still finding its weight")
    func isolation() throws {
        let curl = try exercise("lying-leg-curl")
        let warm = WarmUpPlan.steps(curl, before: .init(loadLb: 90, reps: 12, warm: true, calibrating: false), gym: gym)
        let finding = WarmUpPlan.steps(
            curl, before: .init(loadLb: 90, reps: 12, warm: true, calibrating: true), gym: gym)
        #expect(warm.isEmpty)
        #expect(finding.count == 1)
    }
}
