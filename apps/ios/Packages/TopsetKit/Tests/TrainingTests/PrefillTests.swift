import Testing

@testable import Training

@Suite("Prefill")
struct PrefillTests {
    let range = Bounds(min: 6, max: 8)

    @Test("at last time's load, each set starts from what it hit")
    func sameLoad() {
        let last = [
            SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
            SetInput(type: .working, loadLb: 185, reps: 7, rpe: 9),
        ]
        let rows = Prefill.workingSets(sets: 3, reps: range, loadLb: 185, last: last)
        #expect(rows.map(\.reps) == [8, 7, 7])
        #expect(rows.allSatisfy { $0.loadLb == 185 && $0.type == .working })
    }

    @Test("a set that fell short last time aims for the bottom of the range, never under it")
    func neverUnder() {
        let last = [
            SetInput(type: .working, loadLb: 25, reps: 8, rpe: 9),
            SetInput(type: .working, loadLb: 25, reps: 11, rpe: 9),
        ]
        let rows = Prefill.workingSets(sets: 3, reps: Bounds(min: 10, max: 14), loadLb: 25, last: last)
        #expect(rows.map(\.reps) == [10, 11, 11])
    }

    @Test("a set that went past the range last time aims for the top of it, never over it")
    func neverOver() {
        let last = [6, 7, 7, 7].map { SetInput(type: .working, loadLb: 210, reps: $0, rpe: 9) }
        let rows = Prefill.workingSets(sets: 4, reps: Bounds(min: 4, max: 6), loadLb: 210, last: last)
        #expect(rows.map(\.reps) == [6, 6, 6, 6])
    }

    @Test("at a new load, every set starts at the bottom of the range")
    func newLoad() {
        let last = [SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8)]
        let rows = Prefill.workingSets(sets: 3, reps: range, loadLb: 190, last: last)
        #expect(rows.map(\.reps) == [6, 6, 6])
    }

    @Test("the first time, the weight is left for the lifter to pick")
    func firstTime() {
        let rows = Prefill.workingSets(sets: 3, reps: range, loadLb: nil, last: [])
        #expect(rows.count == 3)
        #expect(rows.allSatisfy { $0.loadLb == nil && $0.reps == 6 })
    }

    @Test("Add set copies the last row, with its reps inside the range")
    func nextRow() {
        let row = Prefill.nextRow(after: [Prefill.Row(type: .working, loadLb: 185, reps: 8)])
        #expect(row == Prefill.Row(type: .working, loadLb: 185, reps: 8))
        #expect(Prefill.nextRow(after: []).loadLb == nil)
        #expect(Prefill.nextRow(after: [row], reps: Bounds(min: 10, max: 14)).reps == 10)
        #expect(Prefill.nextRow(after: [row], reps: Bounds(min: 4, max: 6)).reps == 6)
    }

    @Test("last time reads 185 × 8, 8, 7 @ 9, an old 8.5 rounded up")
    func lastTime() {
        let sets = [
            SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
            SetInput(type: .working, loadLb: 185, reps: 7, rpe: 8.5),
        ]
        #expect(Prefill.lastTimeText(sets) == "185 × 8, 8, 7 @ 9")
        #expect(Prefill.lastTimeText([]) == nil)
    }

    @Test("last time gives each weight its own run when the weight changed")
    func lastTimeMixedLoads() {
        let sets = [
            SetInput(type: .working, loadLb: 240, reps: 4, rpe: nil),
            SetInput(type: .working, loadLb: 235, reps: 4, rpe: nil),
            SetInput(type: .working, loadLb: 235, reps: 4, rpe: nil),
            SetInput(type: .working, loadLb: 235, reps: 4, rpe: nil),
        ]
        #expect(Prefill.lastTimeText(sets) == "240 × 4 · 235 × 4, 4, 4")
    }

    @Test("last time reads a hold in time and a rower as a piece with its time")
    func lastTimeMeasured() {
        let hold = SetColumns(tracking: .time, loadMode: .repsOnly)
        let holds = [
            SetInput(type: .warmup, loadLb: nil, reps: nil, rpe: nil, durationS: 20),
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 45),
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 50),
        ]
        #expect(Prefill.lastTimeText(holds, columns: hold) == "0:45, 0:50")
        let rower = SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .metres)
        let piece = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 118, distanceM: 500)
        #expect(Prefill.lastTimeText([piece], columns: rower) == "500 m in 1:58")
        let bench = SetColumns(tracking: .weightReps, loadMode: .weight)
        #expect(
            Prefill.lastTimeText([SetInput(type: .working, loadLb: 185, reps: 8, rpe: nil)], columns: bench)
                == "185 × 8")
    }

    @Test("a top set's back-offs drop by the percent and snap; the top set stays")
    func backOffs() {
        let rows = Prefill.workingSets(sets: 3, reps: Bounds(min: 3, max: 5), loadLb: 300, last: [])
        let snapped = Prefill.backOffs(rows, pct: 10) { ($0 / 5).rounded() * 5 }
        #expect(snapped.map(\.loadLb) == [300, 270, 270])
        #expect(snapped.map(\.reps) == [3, 3, 3])
        let empty = Prefill.workingSets(sets: 2, reps: nil, loadLb: nil, last: [])
        #expect(Prefill.backOffs(empty, pct: 10) { $0 } == empty)
    }
}
