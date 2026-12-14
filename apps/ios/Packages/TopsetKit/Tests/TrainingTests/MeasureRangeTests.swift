import Testing

@testable import Training

@Suite("Measure range")
struct MeasureRangeTests {
    @Test("unplanned holds, carries and cardio start from a sensible plan")
    func starting() {
        #expect(
            MeasureRange.starting(tracking: .time, scale: .short, unit: .pounds)
                == MeasureRange(seconds: Bounds(min: 30, max: 60)))
        let carry = MeasureRange.starting(tracking: .weightDistance, scale: .short, unit: .pounds)
        #expect(carry?.distanceM.map { DistanceUnit.short.text($0.min, unit: .pounds) } == "40 yd")
        let row = MeasureRange.starting(tracking: .distanceTime, scale: .metres, unit: .kilograms)
        #expect(row?.distanceM == Bounds(min: 500, max: 500))
        #expect(MeasureRange.starting(tracking: .weightReps, scale: .short) == nil)
    }

    @Test("a range becomes a target and back")
    func roundTrip() {
        let hold = MeasureRange(seconds: Bounds(min: 30, max: 60))
        #expect(hold.target(loadLb: 25) == .time(seconds: 30, maxSeconds: 60, loadLb: 25))
        let piece = MeasureRange(seconds: Bounds(min: 118, max: 118), distanceM: Bounds(min: 500, max: 500))
        #expect(piece.target(loadLb: nil) == .distance(meters: 500, maxMeters: 500, loadLb: nil, seconds: 118))
        #expect(MeasureRange(.distance(meters: 500, maxMeters: nil, loadLb: nil, seconds: 118)) == piece)
        #expect(MeasureRange(.time(seconds: 30, maxSeconds: 60)) == hold)
        #expect(MeasureRange(Target.rpe) == nil)
    }
}
