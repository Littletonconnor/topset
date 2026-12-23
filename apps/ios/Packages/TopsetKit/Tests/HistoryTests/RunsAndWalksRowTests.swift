import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Runs and walks row")
struct RunsAndWalksRowTests {
    private func outing(_ day: String, miles: Double, walk: Bool = false) -> RunSummary {
        RunSummary(
            workoutID: day, exerciseID: walk ? RunExercises.walk : RunExercises.outdoor, name: "", localDate: day,
            startedAt: LocalDate.date(from: day) ?? .distantPast, metres: miles * RunUnit.mi.metres, seconds: 600,
            detail: nil, source: nil)
    }

    private var now: Date { LocalDate.date(from: "2026-12-22") ?? .now }

    @Test("leads with this week's distance, then the last one")
    func thisWeek() throws {
        let figures = try #require(
            RunsAndWalksRow.Figures([outing("2026-12-21", miles: 3), outing("2026-12-14", miles: 6)], now: now))
        #expect(figures.title == "3 mi this week")
        #expect(figures.detail == "Last run yesterday, 3 mi")
        #expect(figures.exerciseID == RunExercises.outdoor)
    }

    @Test("a week with nothing yet leads with the last one")
    func quietWeek() throws {
        let figures = try #require(
            RunsAndWalksRow.Figures([outing("2026-12-20", miles: 0.61, walk: true)], now: now))
        #expect(figures.exerciseID == RunExercises.walk)
        #expect(figures.title.hasPrefix("Last walk "))
        #expect(figures.title.hasSuffix(", 0.61 mi"))
        #expect(RunsAndWalksRow.Figures([], now: now) == nil)
    }
}
