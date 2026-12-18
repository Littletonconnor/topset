import Testing

@testable import Training

@Suite("Check-in signals")
struct CheckInSignalsTests {
    static func session(_ date: String, load: Double, reps: Int, rpe: Double) -> Exposure {
        Exposure(localDate: date, sets: [SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe)])
    }

    static func slot(_ history: [Exposure], group: MuscleGroup = .chest, sets: Int = 3, key: String = "a.1")
        -> ReviewSlot
    {
        ReviewSlot(
            dayKey: "a", slotKey: key, exerciseId: "barbell-bench-press", sets: sets, reps: Bounds(min: 6, max: 8),
            rpe: Bounds(min: 8, max: 8), group: group, mechanic: .compound,
            exercise: .init(loadingType: .barbell, tracking: .weightReps), history: history, blocksAtRange: 1)
    }

    @Test("the same weight rated a rep harder this week reads +1")
    func harder() {
        let slot = Self.slot([
            Self.session("2026-12-15", load: 200, reps: 6, rpe: 9),
            Self.session("2026-12-08", load: 205, reps: 6, rpe: 9),
            Self.session("2026-12-01", load: 200, reps: 6, rpe: 8),
        ])
        #expect(CheckInSignals.ratingShift(slot, since: "2026-12-14") == 1)
    }

    @Test("nothing to compare without a newer session or an earlier one at the same weight")
    func noPair() {
        let old = Self.slot([Self.session("2026-12-08", load: 200, reps: 6, rpe: 9)])
        #expect(CheckInSignals.ratingShift(old, since: "2026-12-14") == nil)
        let new = Self.slot([
            Self.session("2026-12-15", load: 200, reps: 6, rpe: 9),
            Self.session("2026-12-08", load: 205, reps: 6, rpe: 8),
        ])
        #expect(CheckInSignals.ratingShift(new, since: "2026-12-14") == nil)
    }

    @Test("two more chest sets go one to each chest lift")
    func edits() {
        let slots = [Self.slot([], key: "a.1"), Self.slot([], key: "a.2"), Self.slot([], group: .back, key: "a.3")]
        let edits = CheckInSignals.edits(slots, group: .chest, change: 2)
        #expect(edits.count == 2)
        #expect(CheckInSignals.edits(slots, group: .chest, change: 0).isEmpty)
    }
}
