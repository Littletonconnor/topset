import Contracts
import Testing

@testable import Programs

@MainActor
@Suite("Ready-made program day")
struct ReadyDayScreenTests {
    private func day(on weekday: Weekday?) -> ProgramDay {
        let press = Prescription(
            slotKey: "push.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe
        )
        return ProgramDay(dayKey: "push", name: "Push", weekday: weekday, prescriptions: [press])
    }

    @Test("when and how long stand on one line, what's in it on the next")
    func line() {
        #expect(ReadyDayScreen.line(day(on: .mon)) == "Monday · ~10 min\n1 exercise · 3 sets")
        #expect(ReadyDayScreen.line(day(on: nil)) == "~10 min\n1 exercise · 3 sets")
    }
}
