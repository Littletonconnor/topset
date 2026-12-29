import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("A lift's line in the first month")
struct FirstMonthRowTests {
    private func lift(_ now: (Double, Int)) -> FirstMonth.Lift? {
        FirstMonth.lift(
            CalibrationExercise(
                id: "machine-chest-press", loadingType: .machine, tracking: .weightReps, mechanic: .compound,
                movementPattern: "horizontal_push"),
            days: [("2026-11-30", (60.0, 12)), ("2026-12-25", now)].map { date, set in
                FirstMonth.Day(
                    localDate: date, sets: [SetInput(type: .working, loadLb: set.0, reps: set.1, rpe: 8)])
            }
        ) { _ in true }
    }

    @Test("a lift that went up says how far, one that didn't says what to go for")
    func next() throws {
        let up = FirstMonthText.row(try #require(lift((70, 12))))
        #expect(up.gained == "10 lb")
        #expect(up.detail == "from 60")
        #expect(up.now == "70 lb")
        let same = FirstMonthText.row(try #require(lift((60, 12))))
        #expect(same.gained == nil)
        #expect(same.detail == "60 × 12 both times")
        // Its place is for what to go for.
        #expect(same.now == nil)
        #expect(FirstMonthRow.goal("65 × 8") == "Go for 65 × 8")
    }
}
