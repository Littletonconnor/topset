import Testing

@testable import Training

@Suite("Block recap")
struct BlockRecapTests {
    private func set(_ load: Double?, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: nil)
    }

    @Test("each lift's first best against its best since, only the lifts that went up")
    func rows() {
        let recap = BlockRecap([
            .init(id: "bench", name: "Bench", sessions: [[set(185, 8)], [set(190, 8)], [set(200, 8)]]),
            .init(id: "row", name: "Row", sessions: [[set(165, 10)], [set(165, 9)]]),
            .init(id: "pull-up", name: "Pull-Up", sessions: [[set(nil, 8)], [set(nil, 11)]]),
            .init(id: "curl", name: "Curl", sessions: [[set(30, 12)]]),
        ])
        #expect(recap.compared == 3)
        #expect(recap.rows.map(\.name) == ["Pull-Up", "Bench"])
        #expect(recap.rows.map(\.id) == ["pull-up", "bench"])
        #expect(recap.rows.last?.text == "185 × 8 → 200 × 8")
        #expect(recap.rows.first?.text == "8 → 11 reps")
        #expect(recap.headline == "2 of 3 lifts went up on this program.")
    }

    @Test("nothing to compare says nothing")
    func empty() {
        #expect(BlockRecap([]).headline == nil)
        #expect(BlockRecap([.init(id: "squat", name: "Squat", sessions: [[set(225, 5)]])]).rows.isEmpty)
        let flat = BlockRecap([.init(id: "squat", name: "Squat", sessions: [[set(225, 5)], [set(225, 5)]])])
        #expect(flat.compared == 1)
        #expect(flat.headline == nil)
    }
}
