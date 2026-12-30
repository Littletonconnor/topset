import Store
import Testing

@Suite("HIIT plan")
struct HIITPlanTests {
    private let squat = HIITMove(exerciseID: "goblet-squat", name: "Goblet Squat", loadLb: 35)

    @Test("its length counts the work and both rests, and none after the last round")
    func minutes() {
        var plan = HIITPlan(moves: [squat, squat, squat, squat], rounds: 3)
        // 3 × (4 × 40 s + 3 × 15 s) + 2 × 60 s = 735 s.
        #expect(plan.minutes == 12)
        plan.moves = [HIITMove(exerciseID: "plank", name: "Plank", amount: .seconds(20))]
        plan.rounds = 1
        #expect(plan.minutes == 1)
    }

    @Test("a changed move keeps its place, and a new one goes last")
    func put() {
        let plank = HIITMove(exerciseID: "plank", name: "Plank")
        var plan = HIITPlan(moves: [squat, plank])
        var heavier = squat
        heavier.loadLb = 50
        plan.put(heavier)
        #expect(plan.moves.map(\.loadLb) == [50, nil])
        plan.put(HIITMove(exerciseID: "burpee", name: "Burpee"))
        #expect(plan.moves.map(\.name) == ["Goblet Squat", "Plank", "Burpee"])
    }
}
