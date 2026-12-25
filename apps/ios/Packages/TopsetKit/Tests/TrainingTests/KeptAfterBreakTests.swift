import Testing

@testable import Training

@Suite("Kept after a break")
struct KeptAfterBreakTests {
    private func kept(
        _ name: String, _ today: (Double?, Int), was: (Double?, Int), assisted: Bool = false
    ) -> KeptAfterBreak? {
        func set(_ load: Double?, _ reps: Int) -> [SetInput] {
            [SetInput(type: .working, loadLb: load, reps: reps, rpe: nil)]
        }
        return KeptAfterBreak(
            exerciseID: name, name: name, today: set(today.0, today.1), last: set(was.0, was.1), assisted: assisted)
    }

    @Test("today's top set is read against the one before the break")
    func change() throws {
        let press = try #require(kept("Leg Press", (165, 11), was: (170, 11)))
        #expect(press.loadChange == -5)
        #expect(press.repsChange == 0)
    }

    @Test("a lift that lost a fifth of its strength, an assisted one and a new one are left out")
    func leftOut() {
        #expect(kept("Bench", (100, 8), was: (135, 8)) == nil)
        #expect(kept("Assisted Pull-Up", (40, 8), was: (45, 8), assisted: true) == nil)
        #expect(KeptAfterBreak(exerciseID: "a", name: "a", today: [], last: []) == nil)
    }

    @Test("a lift without a weight is read by its reps")
    func bodyweight() throws {
        #expect(try #require(kept("Pull-Up", (nil, 9), was: (nil, 10))).repsChange == -1)
        #expect(kept("Pull-Up", (nil, 5), was: (nil, 10)) == nil)
    }

    @Test("the two lifts that kept the most lead")
    func best() {
        let lifts = [
            kept("Row", (90, 8), was: (100, 8)), kept("Squat", (200, 5), was: (200, 5)),
            kept("Press", (95, 8), was: (100, 8)),
        ].compactMap(\.self)
        #expect(KeptAfterBreak.best(lifts).map(\.name) == ["Squat", "Press"])
    }
}
