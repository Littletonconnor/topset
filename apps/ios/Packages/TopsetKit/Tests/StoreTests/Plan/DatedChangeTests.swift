import Contracts
import Foundation
import Store
import Testing

@Suite("DatedChange")
@MainActor
struct DatedChangeTests {
    private let day = ProgramDay(
        dayKey: "lower-a", name: "Lower A", weekday: .tue,
        prescriptions: [
            Prescription(
                slotKey: "lower-a.1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 5, max: 8), target: .rpe)
        ])

    @Test("a whole-day change reads as one phrase")
    func summaries() {
        #expect(DatedChange.summary(of: [.skipDay], in: day) == "Rest day")
        let lighter: [AdjustOp] = [.scaleLoad(slotKey: nil, pct: -10), .changeSets(slotKey: nil, delta: -1)]
        #expect(DatedChange.summary(of: lighter, in: day) == "Lighter day")
        #expect(DatedChange.summary(of: [.skipExercise(slotKey: "lower-a.1")], in: day) == "Skipped Back Squat")
    }

    @Test("a rest day wins, and the last move says where the session runs")
    func kinds() {
        #expect(DatedChange.kind(of: [.scaleLoad(slotKey: nil, pct: -10)]) == .changed)
        #expect(DatedChange.kind(of: [.moveDay(to: "2026-12-17"), .skipDay]) == .rest)
        let moved = DatedChange.kind(of: [.moveDay(to: "2026-12-17"), .moveDay(to: "2026-12-18")])
        #expect(moved == .moved(ProgramBook.date(from: "2026-12-18") ?? .now))
    }

    @Test("the reason names the AI that sent it; the lifter's own change has none")
    func reasonLine() {
        let planned = ProgramBook.date(from: "2026-12-15")
        let ai = DatedChange(
            week: 3, dayKey: "lower-a", name: "Lower A", plannedOn: planned, kind: .changed, summary: "Lighter day",
            reason: "Zero sleep", author: "Claude")
        #expect(ai.reasonLine == "Claude: Zero sleep")
        #expect(ai.runsOn == planned)
        let own = DatedChange(
            week: 3, dayKey: "lower-a", name: "Lower A", plannedOn: planned, kind: .rest, summary: "Rest day")
        #expect(own.reasonLine == nil)
        #expect(own.runsOn == nil)
    }
}
