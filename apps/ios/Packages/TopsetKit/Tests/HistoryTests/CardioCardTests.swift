import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio card")
struct CardioCardTests {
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
            CardioCard.Figures([outing("2026-12-21", miles: 3), outing("2026-12-14", miles: 6)], now: now))
        #expect(figures.title == "3 mi this week")
        #expect(figures.detail == "Outdoor run yesterday, 3 mi")
        #expect(figures.exerciseID == RunExercises.outdoor)
    }

    @Test("once there is anything but runs and walks, it leads with this week's time")
    func inTime() throws {
        var spin = outing("2026-12-22", miles: 0)
        spin.exerciseID = "spin-bike"
        spin.seconds = 2700
        let figures = try #require(CardioCard.Figures([outing("2026-12-21", miles: 3), spin], now: now))
        #expect(figures.title == "55 min this week")
        #expect(figures.detail == "Spin class today, 45 min")
        #expect(figures.exerciseID == "spin-bike")
    }

    @Test("a week with nothing yet leads with the last one")
    func quietWeek() throws {
        let figures = try #require(
            CardioCard.Figures([outing("2026-12-20", miles: 0.61, walk: true)], now: now))
        #expect(figures.exerciseID == RunExercises.walk)
        #expect(figures.title.hasPrefix("Outdoor walk "))
        #expect(figures.title.hasSuffix(", 0.61 mi"))
        #expect(CardioCard.Figures([], now: now) == nil)
    }

    @Test("the row has a name for VoiceOver before its figures load")
    func spoken() throws {
        #expect(CardioCard.spoken(nil) == "Cardio")
        let figures = try #require(CardioCard.Figures([outing("2026-12-21", miles: 3)], now: now))
        #expect(CardioCard.spoken(figures) == "3 mi this week, Outdoor run yesterday, 3 mi")
    }
}
