import Foundation
import Store
import Testing

@testable import Programs

@Suite("Report figures")
struct ReportFiguresTests {
    private func week(_ id: String, workouts: Int, sets: Int) -> WeekReport {
        WeekReport(
            id: id, start: .now, end: .now, workouts: workouts, workingSets: sets, checkInID: nil,
            checkInHeadline: nil)
    }

    @Test("a weekly check-in counts its week and compares sessions with the week before")
    func weekly() {
        let weeks = [
            week("2026-12-07", workouts: 4, sets: 52),
            week("2026-11-30", workouts: 3, sets: 40),
        ]
        let figures = ReportFigures(weeks: weeks, from: "2026-12-07", to: "2026-12-13", weekly: true)
        #expect(figures.sessions == 4)
        #expect(figures.sets == 52)
        #expect(figures.sessionsDelta == "+1 vs last")
    }

    @Test("a block review adds up every week in its period, with no comparison")
    func block() {
        let weeks = [
            week("2026-12-14", workouts: 2, sets: 20),
            week("2026-12-07", workouts: 4, sets: 52),
            week("2026-11-30", workouts: 3, sets: 40),
            week("2026-11-23", workouts: 1, sets: 9),
        ]
        let figures = ReportFigures(weeks: weeks, from: "2026-12-01", to: "2026-12-13", weekly: false)
        #expect(figures.sessions == 7)
        #expect(figures.sets == 92)
        #expect(figures.sessionsDelta == nil)
    }
}
