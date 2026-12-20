import Foundation
import Testing
import Training

@testable import Store

@Suite("Month recap")
struct MonthRecapTests {
    private func day(_ date: String, _ load: Double, reps: Int = 5, lift: String = "back-squat") -> MonthRecap.Day {
        MonthRecap.Day(
            exerciseID: lift, localDate: date, sets: [SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)])
    }

    @Test("a new best beats every earlier day of its lift; a lift's first day never is one")
    func newBests() {
        let days = [
            day("2026-09-10", 200), day("2026-11-03", 210), day("2026-11-10", 205), day("2026-11-17", 215),
            day("2026-11-05", 100, lift: "barbell-bench-press"),
        ]
        let progress = MonthRecap.progress(days, from: "2026-11-01", since: "2026-08-02")
        #expect(progress.newBests == 2)
    }

    @Test("lifts that moved compare the month's best with the 3 months before, most moved first, at most 3")
    func lifts() {
        let days = [
            day("2026-10-01", 200), day("2026-11-20", 220),
            day("2026-10-01", 100, lift: "barbell-bench-press"), day("2026-11-20", 103, lift: "barbell-bench-press"),
            day("2026-10-01", 300, lift: "deadlift"), day("2026-11-20", 300, lift: "deadlift"),
            day("2026-07-01", 50, lift: "overhead-press"), day("2026-11-20", 80, lift: "overhead-press"),
        ]
        let lifts = MonthRecap.progress(days, from: "2026-11-01", since: "2026-08-02").lifts
        #expect(lifts.map(\.exerciseID) == ["back-squat", "barbell-bench-press"])
        #expect(lifts.first?.percent == 10)
    }
}
