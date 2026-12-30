import Contracts
import Foundation
import Testing

@testable import Programs

@MainActor
@Suite("A day in a program's week")
struct ProgramDayRowTests {
    private let day = ProgramDay(
        dayKey: "lower", name: "Lower", weekday: .wed,
        prescriptions: [
            Prescription(
                slotKey: "lower.1", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 4, max: 6),
                target: .load(lb: 250)),
            Prescription(
                slotKey: "lower.2", exerciseID: "lying-leg-curl", sets: 3, reps: WireRange(min: 10, max: 12),
                target: .rpe),
        ])

    private func row(
        done: Bool = false, missed: Bool = false, result: String? = nil, changes: [AdjustOp] = []
    ) -> ProgramDayRow {
        ProgramDayRow(
            day: day, date: .now, done: done, result: result, missed: missed,
            thisWeek: DayWeek(day: day, deload: nil, changes: changes), onOpen: {})
    }

    @Test("a day trained late is done, never Not trained")
    func doneLate() {
        #expect(row(missed: true).detail == "Not trained")
        #expect(row(done: true, missed: true).detail.hasPrefix("2 exercises"))
        #expect(row(done: true, missed: true, result: "Top set").detail == "Top set")
    }

    @Test("a day a stopped program never got to isn't marked as today's")
    func stopped() {
        var stopped = row()
        #expect(stopped.isToday)
        stopped.order = "After that"
        #expect(!stopped.isToday)
    }

    @Test("a narrow phone keeps the whole lift and drops the count of exercises")
    func brief() throws {
        let brief = try #require(row().brief)
        #expect(row().detail == "\(brief) · 2 exercises")
        #expect(row(done: true).brief == nil)
        #expect(row(missed: true).brief == nil)
        let changed = row(changes: [.changeSets(slotKey: "lower.1", delta: -1)])
        #expect(changed.brief == "Changed this week")
        #expect(changed.detail.hasPrefix("Changed this week · "))
    }

    @Test("a long lift's set goes under it whole on a day done")
    func setBelow() {
        #expect(ProgramDayRow.setBelow("Barbell Bench Press 195 × 8 @ 7") == "Barbell Bench Press\n195 × 8 @ 7")
        #expect(ProgramDayRow.setBelow("Plank 0:45") == "Plank 0:45")
    }
}
