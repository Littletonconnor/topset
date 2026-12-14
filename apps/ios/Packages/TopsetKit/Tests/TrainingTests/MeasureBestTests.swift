import Testing

@testable import Training

@Suite("Measure best")
struct MeasureBestTests {
    private func set(_ type: SetType = .working, load: Double? = nil, seconds: Double? = nil, metres: Double? = nil)
        -> SetInput
    {
        SetInput(type: type, loadLb: load, reps: nil, rpe: nil, durationS: seconds, distanceM: metres)
    }

    @Test("each measured type has its own best; lifts chart their 1RM")
    func kinds() {
        #expect(MeasureBest(.time) == .longestHold)
        #expect(MeasureBest(.weightTime) == .longestHold)
        #expect(MeasureBest(.weightDistance) == .heaviestCarry)
        #expect(MeasureBest(.distanceTime) == .farthest)
        #expect(MeasureBest(.weightReps) == nil)
        #expect(MeasureBest(.assistedReps) == nil)
    }

    @Test("the best working set counts; warm-ups don't")
    func values() {
        let holds = [set(.warmup, seconds: 90), set(seconds: 45), set(seconds: 62)]
        #expect(MeasureBest.longestHold.value(of: holds, tracking: .time) == 62)
        let carries = [set(load: 70, metres: 40), set(load: 90, metres: 30)]
        #expect(MeasureBest.heaviestCarry.value(of: carries, tracking: .weightDistance) == 90)
        let rows = [set(seconds: 118, metres: 500), set(seconds: 500, metres: 2000)]
        #expect(MeasureBest.farthest.value(of: rows, tracking: .distanceTime) == 2000)
        #expect(MeasureBest.farthest.value(of: [set(seconds: 60)], tracking: .distanceTime) == nil)
    }

    @Test("bests and their change read in the lifter's units")
    func text() {
        #expect(MeasureBest.longestHold.text(65, scale: .short, unit: .pounds) == "1:05")
        #expect(MeasureBest.heaviestCarry.text(70, scale: .short, unit: .pounds) == "70 lb")
        #expect(MeasureBest.farthest.text(2000, scale: .metres, unit: .pounds) == "2,000 m")
        #expect(MeasureBest.longestHold.changeText(15, scale: .short, unit: .pounds) == "+0:15")
        #expect(MeasureBest.heaviestCarry.changeText(-10, scale: .short, unit: .pounds) == "−10 lb")
        #expect(MeasureBest.farthest.changeText(0, scale: .metres, unit: .pounds) == nil)
    }

    @Test("the fastest piece is the best pace")
    func fastest() {
        let rows = [set(seconds: 120, metres: 500), set(seconds: 116, metres: 500), set(seconds: 30)]
        let piece = MeasureBest.fastest(rows, scale: .metres)
        #expect(piece?.paceText(unit: .pounds) == "1:56 /500 m")
        #expect(MeasureBest.fastest([set(seconds: 30)], scale: .metres) == nil)
    }
}
