import Testing

@testable import Training

@Suite("Versus last time")
struct VersusLastTimeTests {
    private func set(_ load: Double?, _ reps: Int, warmUp: Bool = false) -> SetInput {
        SetInput(type: warmUp ? .warmup : .working, loadLb: load, reps: reps, rpe: nil)
    }

    @Test("more reps at the same top weight is a gain, said in reps")
    func moreReps() {
        let gain = VersusLastTime.gain(
            name: "Back Squat", today: [set(225, 5), set(225, 5), set(225, 4)], last: [set(225, 4), set(225, 4)])
        #expect(gain?.gain == .moreReps(1))
        #expect(gain?.text == "Back Squat 225 × 5, 1 more rep than last time.")
    }

    @Test("a heavier top set is a gain when it's as strong a set")
    func heavier() {
        let gain = VersusLastTime.gain(name: "Bench", today: [set(195, 8)], last: [set(190, 8)])
        #expect(gain?.gain == .heavier(byLb: 5))
        #expect(VersusLastTime.gain(name: "Bench", today: [set(245, 1)], last: [set(225, 8)]) == nil)
    }

    @Test("a same or lighter day, no history or warm-ups alone lead with nothing")
    func noGain() {
        #expect(VersusLastTime.gain(name: "Row", today: [set(165, 10)], last: [set(165, 10)]) == nil)
        #expect(VersusLastTime.gain(name: "Row", today: [set(155, 10)], last: [set(165, 10)]) == nil)
        #expect(VersusLastTime.gain(name: "Row", today: [set(165, 10)], last: []) == nil)
        #expect(VersusLastTime.gain(name: "Row", today: [set(200, 10, warmUp: true)], last: [set(165, 10)]) == nil)
    }

    @Test("bodyweight lifts compare reps")
    func bodyweight() {
        let gain = VersusLastTime.gain(name: "Pull-Up", today: [set(nil, 9)], last: [set(nil, 7)])
        #expect(gain?.text == "Pull-Up 9 reps, 2 more reps than last time.")
        let first = VersusLastTime.gain(name: "Pull-Up", today: [set(nil, 1)], last: [set(nil, 0)])
        #expect(first?.text == "Pull-Up 1 rep, 1 more rep than last time.")
    }

    @Test("on an assisted lift more help is no gain; more reps at the same help is")
    func assisted() {
        #expect(
            VersusLastTime.gain(name: "Assisted Dip", today: [set(60, 8)], last: [set(40, 8)], assisted: true) == nil)
        let gain = VersusLastTime.gain(name: "Assisted Dip", today: [set(40, 9)], last: [set(40, 8)], assisted: true)
        #expect(gain?.gain == .moreReps(1))
    }

    @Test("the set to beat is last time's top working set; bodyweight lifts beat reps")
    func toBeat() {
        let unit = WeightUnit.pounds
        #expect(
            VersusLastTime.toBeat([set(225, 8), set(235, 6), set(300, 3, warmUp: true)], unit: unit) == "Beat 235 × 6")
        #expect(VersusLastTime.toBeat([set(nil, 9)], unit: unit) == "Beat 9 reps")
        #expect(VersusLastTime.toBeat([], unit: unit) == nil)
    }

    @Test("the lead is the biggest gain for its size")
    func lead() {
        let reps = VersusLastTime.gain(name: "Squat", today: [set(225, 6)], last: [set(225, 5)])
        let load = VersusLastTime.gain(name: "Curl", today: [set(35, 10)], last: [set(30, 10)])
        #expect(VersusLastTime.lead([reps, load].compactMap { $0 })?.name == "Curl")
        #expect(VersusLastTime.lead([]) == nil)
    }
}
