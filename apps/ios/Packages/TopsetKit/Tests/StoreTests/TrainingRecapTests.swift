import Foundation
import Testing
import Training

@testable import Store

@Suite("Training recap")
struct TrainingRecapTests {
    private func day(_ date: String, _ load: Double, reps: Int = 5, lift: String = "back-squat") -> TrainingRecap.Day {
        TrainingRecap.Day(
            exerciseID: lift, localDate: date, sets: [SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)])
    }

    @Test("a new best beats every earlier day of its lift; a lift's first day never is one")
    func newBests() {
        let days = [
            day("2026-09-10", 200), day("2026-11-03", 210), day("2026-11-10", 205), day("2026-11-17", 215),
            day("2026-11-05", 100, lift: "barbell-bench-press"),
        ]
        let progress = TrainingRecap.progress(days, from: "2026-11-01", against: .since("2026-08-02"))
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
        let lifts = TrainingRecap.progress(days, from: "2026-11-01", against: .since("2026-08-02")).lifts
        #expect(lifts.map(\.exerciseID) == ["back-squat", "barbell-bench-press"])
        #expect(lifts.first?.percent == 10)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: .iso, year: year, month: month, day: day).date ?? .distantPast
    }

    @Test("a year's lifts compare the best since with the first 4 weeks each was trained in it")
    func yearLifts() {
        let days = [
            day("2025-12-20", 260), day("2026-01-05", 200), day("2026-01-30", 210), day("2026-06-01", 252),
            day("2026-11-20", 100, lift: "barbell-bench-press"), day("2026-12-01", 110, lift: "barbell-bench-press"),
        ]
        let lifts = TrainingRecap.progress(days, from: "2026-01-01", against: .firstWeeks).lifts
        #expect(lifts.map(\.exerciseID) == ["back-squat"])
        #expect(lifts.first?.percent == 20)
    }

    @Test("a month splits at its Mondays, first and last weeks cut to the month")
    func weeks() {
        let parts = TrainingRecap.parts(
            of: .month(date(2026, 11, 1)), trainedOn: ["2026-11-01", "2026-11-02", "2026-11-08", "2026-11-30"],
            bestOn: ["2026-11-08"])
        // November 2026 starts on a Sunday and ends on a Monday.
        #expect(parts.map(\.days) == [1, 2, 0, 0, 0, 1])
        #expect(parts.map(\.best) == [0, 1, 0, 0, 0, 0])
        #expect(
            parts.map { LocalDate.string(for: $0.start, calendar: .iso) }.prefix(2) == ["2026-11-01", "2026-11-02"])
    }

    @Test("a year splits into its twelve months")
    func months() {
        let parts = TrainingRecap.parts(
            of: .year(date(2026, 1, 1)), trainedOn: ["2026-01-31", "2026-02-01", "2026-12-31"])
        #expect(parts.map(\.days) == [1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1])
    }
}
