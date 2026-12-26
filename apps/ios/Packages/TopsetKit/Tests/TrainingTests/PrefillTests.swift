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
        let rows = Prefill.workingSets(.init(sets: 3, reps: range, loadLb: 185), last: last)
        #expect(rows.map(\.reps) == [8, 7, 7])
        #expect(rows.allSatisfy { $0.loadLb == 185 && $0.type == .working })
    }

    @Test("a set that fell short last time aims for the bottom of the range, never under it")
    func neverUnder() {
        let last = [
            SetInput(type: .working, loadLb: 25, reps: 8, rpe: 9),
            SetInput(type: .working, loadLb: 25, reps: 11, rpe: 9),
        ]
        let rows = Prefill.workingSets(.init(sets: 3, reps: Bounds(min: 10, max: 14), loadLb: 25), last: last)
        #expect(rows.map(\.reps) == [10, 11, 11])
    }

    @Test("a set that went past the range last time aims for the top of it, never over it")
    func neverOver() {
        let last = [6, 7, 7, 7].map { SetInput(type: .working, loadLb: 210, reps: $0, rpe: 9) }
        let rows = Prefill.workingSets(.init(sets: 4, reps: Bounds(min: 4, max: 6), loadLb: 210), last: last)
        #expect(rows.map(\.reps) == [6, 6, 6, 6])
    }

    @Test("at a new load, every set starts at the bottom of the range")
    func newLoad() {
        let last = [SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8)]
        let rows = Prefill.workingSets(.init(sets: 3, reps: range, loadLb: 190), last: last)
        #expect(rows.map(\.reps) == [6, 6, 6])
    }

    /// Sets at `loads` × `reps`, rated RPE 8.
    private func done(_ sets: (Double?, Int)...) -> [SetInput] {
        sets.map { SetInput(type: .working, loadLb: $0.0, reps: $0.1, rpe: 8) }
    }

    @Test("a small lift opens with set 1 a step up, low in its reps, and the rest where they were")
    func firstSetHeavier() {
        let climb = Climb(firstSets: FirstSets(sets: 1, loadLb: 20, reps: Bounds(min: 5, max: 8)))
        let reps = Bounds(min: 8, max: 12)
        let first = Prefill.workingSets(
            .init(sets: 3, reps: reps, loadLb: 15, climb: climb), last: done((15, 12), (15, 12), (15, 11)))
        #expect(first.map(\.loadLb) == [20, 15, 15])
        #expect(first.map(\.reps) == [5, 12, 11])
        let second = Prefill.workingSets(
            .init(sets: 3, reps: reps, loadLb: 15, climb: climb), last: done((20, 6), (15, 12), (15, 12)))
        #expect(second.map(\.reps) == [6, 12, 12])
    }

    @Test("sets that catch up with the first ones start from what those hit, not from their lighter reps")
    func restCatchUp() {
        let last = done((20, 9), (20, 8), (15, 12))
        let rows = Prefill.workingSets(.init(sets: 3, reps: Bounds(min: 8, max: 12), loadLb: 20), last: last)
        #expect(rows.map(\.loadLb) == [20, 20, 20])
        #expect(rows.map(\.reps) == [9, 8, 9])
    }

    @Test("a first set that comes back down picks up at the reps the others hit there")
    func firstSetBackDown() {
        let last = done((20, 2), (15, 11), (15, 11))
        let rows = Prefill.workingSets(.init(sets: 3, reps: Bounds(min: 8, max: 12), loadLb: 15), last: last)
        #expect(rows.map(\.reps) == [11, 11, 11])
    }

    @Test("one more rep goes on one set, past the top of the range when the rule asks")
    func oneMoreRep() {
        let pullUps = Prefill.workingSets(
            .init(sets: 3, reps: Bounds(min: 6, max: 10), loadLb: 0, climb: Climb(oneMore: 1)),
            last: done((nil, 7), (nil, 6), (nil, 6)))
        #expect(pullUps.map(\.reps) == [7, 7, 6])
        let raises = Prefill.workingSets(
            .init(sets: 3, reps: Bounds(min: 8, max: 12), loadLb: 15, climb: Climb(oneMore: 0)),
            last: done((15, 13), (15, 12), (15, 12)))
        #expect(raises.map(\.reps) == [14, 12, 12])
    }

    @Test("the first time, the weight is left for the lifter to pick")
    func firstTime() {
        let rows = Prefill.workingSets(.init(sets: 3, reps: range, loadLb: nil), last: [])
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
        let rows = Prefill.workingSets(.init(sets: 3, reps: Bounds(min: 3, max: 5), loadLb: 300), last: [])
        let snapped = Prefill.backOffs(rows, pct: 10) { ($0 / 5).rounded() * 5 }
        #expect(snapped.map(\.loadLb) == [300, 270, 270])
        #expect(snapped.map(\.reps) == [3, 3, 3])
        let empty = Prefill.workingSets(.init(sets: 2, reps: nil, loadLb: nil), last: [])
        #expect(Prefill.backOffs(empty, pct: 10) { $0 } == empty)
    }
}
