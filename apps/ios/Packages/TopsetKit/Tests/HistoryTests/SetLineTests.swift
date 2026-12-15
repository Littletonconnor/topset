import Testing
import Training

@testable import History

@Suite("Set line")
struct SetLineTests {
    func set(_ load: Double?, _ reps: Int?, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    @Test("one line per weight, warm-ups left out, RPE of each set under it")
    func weights() {
        let line = SetLine([set(45, 8, warmup: true), set(100, 6, rpe: 8), set(100, 6, rpe: 8), set(100, 5, rpe: 9)])
        #expect(line.text == "100 lb × 6, 6, 5")
        #expect(line.rpe == "RPE 8, 8, 9")
    }

    @Test("a new weight starts a new group; an unrated set shows a dash")
    func groups() {
        let line = SetLine([set(250, 4, rpe: 9), set(240, 4), set(240, 4, rpe: 8)])
        #expect(line.text == "250 lb × 4 · 240 lb × 4, 4")
        #expect(line.rpe == "RPE 9, –, 8")
    }

    @Test("bodyweight reads BW, and no RPE line when nothing was rated")
    func bodyweight() {
        let line = SetLine([set(nil, 12), set(nil, 10)])
        #expect(line.text == "BW × 12, 10")
        #expect(line.rpe == nil)
        #expect(SetLine([set(45, 8, warmup: true)]).isEmpty)
    }
}
