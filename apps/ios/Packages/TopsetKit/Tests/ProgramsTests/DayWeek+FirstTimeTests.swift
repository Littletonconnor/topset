import Contracts
import Testing
import Training

@testable import Programs

@Suite("A lift with no weight yet, on its day")
struct DayWeekFirstTimeTests {
    private let squat = Prescription(
        slotKey: "lower.1", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 4, max: 6), target: .load(lb: 250))
    private let curl = Prescription(
        slotKey: "lower.2", exerciseID: "lying-leg-curl", sets: 3, reps: WireRange(min: 10, max: 12), target: .rpe)

    private var day: ProgramDay {
        ProgramDay(dayKey: "lower", name: "Lower", weekday: .wed, prescriptions: [squat, curl])
    }

    @Test("a lift with no weight yet says so, with what to do, until it is skipped")
    func firstTime() {
        let first = DayWeek(day: day, deload: nil, changes: [], opening: day, firstTime: ["lower.2"])
        #expect(first.rows.map(\.firstTime) == [false, true])
        #expect(first.firstTimeNote(.rpe)?.contains("rate the set") == true)
        #expect(first.firstTimeNote(.repsLeft)?.contains("reps you had left") == true)
        #expect(DayWeek(day: day, deload: nil, changes: [], opening: day).firstTimeNote(.rpe) == nil)
        let skipped = DayWeek(
            day: day, deload: nil, changes: [.skipExercise(slotKey: "lower.2")], opening: day, firstTime: ["lower.2"])
        #expect(skipped.firstTimeNote(.rpe) == nil)
    }
}
