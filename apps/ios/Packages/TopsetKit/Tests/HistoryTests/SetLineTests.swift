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

    @Test("mini sets join their set with +, drops follow it with ↓, and RPE reads once a set")
    func parts() {
        let mini = { (reps: Int) in SetInput(type: .mini, loadLb: 50, reps: reps, rpe: nil) }
        let line = SetLine([set(50, 12, rpe: 9), mini(4), mini(3)])
        #expect(line.text == "50 lb × 12+4+3")
        #expect(line.rpe == "RPE 9")
        #expect(line.groups[0].done == 1)
        let drop = { (load: Double, reps: Int) in SetInput(type: .drop, loadLb: load, reps: reps, rpe: nil) }
        let drops = SetLine([set(60, 9, rpe: 10), drop(45, 6), drop(35, 4)])
        #expect(drops.text == "60 lb × 9 ↓ 45 lb × 6 ↓ 35 lb × 4")
        #expect(drops.groups.map { $0.isDrop } == [false, true, true])
    }

    @Test("a lift with nothing on it reads in reps, logged at 0 or not, and BW only beside weighted sets")
    func bodyweight() {
        let line = SetLine([set(nil, 12), set(nil, 10)])
        #expect(line.text == "12, 10 reps")
        #expect(SetLine([set(0, 7), set(nil, 6)]).text == "7, 6 reps")
        #expect(SetLine([set(0, 1)]).text == "1 rep")
        #expect(SetLine([set(25, 5), set(0, 8)]).text == "25 lb × 5 · BW × 8")
        #expect(line.rpe == nil)
        #expect(SetLine([set(45, 8, warmup: true)]).isEmpty)
    }

    @Test("each weight counts its logged sets, writes every set's reps, and its RPE range")
    func rows() {
        let line = SetLine([set(265, 7, rpe: 8), set(225, 8, rpe: 8), set(225, 8, rpe: 9), set(225, 7), set(225, nil)])
        let top = line.groups[0]
        let back = line.groups[1]
        #expect(top.done == 1)
        #expect(top.figures == "7")
        #expect(top.rpe == "RPE 8")
        #expect(back.done == 3)
        #expect(back.figures == "8, 8, 7, –")
        #expect(back.rpe == "RPE 8–9")
        let same = SetLine([set(225, 8), set(225, 8)]).groups[0]
        #expect(same.figures == "8, 8")
        #expect(same.rpe == nil)
    }
}
