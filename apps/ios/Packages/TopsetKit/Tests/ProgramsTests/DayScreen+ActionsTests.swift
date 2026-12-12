import Contracts
import Testing

@testable import Programs

@Suite("A day's change, in one line")
struct DayScreenActionsTests {
    private let day = ProgramDay(
        dayKey: "lower", name: "Lower", weekday: .wed,
        prescriptions: [
            Prescription(
                slotKey: "lower.1", exerciseID: "pull-up", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe)
        ])

    @Test("a whole-day change reads as what it is for the day")
    func wholeDay() {
        #expect(DayScreen.summary(of: [.skipDay], in: day) == "Rest day")
        #expect(
            DayScreen.summary(of: [.scaleLoad(slotKey: nil, pct: -10), .changeSets(slotKey: nil, delta: -1)], in: day)
                == "Lighter day")
        #expect(DayScreen.summary(of: [.moveDay(to: "2026-12-18")], in: day).hasPrefix("Moved to "))
    }

    @Test("a change to one exercise keeps the change log's words")
    func oneExercise() {
        let summary = DayScreen.summary(of: [.swapExercise(slotKey: "lower.1", exerciseID: "lat-pulldown")], in: day)
        #expect(summary.contains("→"))
    }
}
