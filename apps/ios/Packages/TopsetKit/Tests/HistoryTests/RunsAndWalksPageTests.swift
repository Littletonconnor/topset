import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Runs and walks page")
struct RunsAndWalksPageTests {
    private let mile = RunUnit.mi.metres

    private func outing(_ day: String, miles: Double, minutes: Double? = 30, walk: Bool = false) -> RunSummary {
        RunSummary(
            workoutID: day + (walk ? "w" : "r"), exerciseID: walk ? RunExercises.walk : RunExercises.outdoor,
            name: "", localDate: day, startedAt: LocalDate.date(from: day) ?? .distantPast, metres: miles * mile,
            seconds: minutes.map { $0 * 60 }, detail: nil, source: nil)
    }

    private var outings: [RunSummary] {
        [
            outing("2026-12-02", miles: 6), outing("2026-12-15", miles: 1, walk: true),
            outing("2026-12-21", miles: 3), outing("2026-12-22", miles: 2, walk: true),
        ]
    }

    @Test("weeks read newest first, each with its own distance, and empty ones are left out of the list")
    func weeks() {
        let page = RunsAndWalksPage(outings, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(page.weeks.map(\.id) == ["2026-12-21", "2026-12-14", "2026-11-30"])
        #expect(page.weeks.map { ($0.metres / mile).rounded() } == [5, 1, 6])
        #expect(page.weeks[0].days.map(\.id) == ["2026-12-22", "2026-12-21"])
        #expect(page.chart.count == 12)
        #expect(page.thisWeek?.runs == 1)
        #expect(page.thisWeek?.walks == 1)
    }

    @Test("records and mile times show only for runs or walks alone")
    func filters() {
        let all = RunsAndWalksPage(outings, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(all.records.isEmpty && all.paces.isEmpty)
        let runs = RunsAndWalksPage(outings, kind: .runs, unit: .mi, today: "2026-12-22")
        #expect(runs.weeks.map(\.id) == ["2026-12-21", "2026-11-30"])
        #expect(runs.paces.map(\.seconds) == [300, 600])
        #expect(runs.records.map(\.title) == ["Fastest mile", "Fastest 5K", "Longest run"])
        let walks = RunsAndWalksPage(outings, kind: .walks, unit: .mi, today: "2026-12-22")
        #expect(walks.weeks.count == 2)
        #expect(walks.records.map(\.title) == ["Fastest mile", "Longest walk"])
    }

    @Test("a full bar is the longest one in the chart's weeks, not one from years back")
    func longest() {
        let old = [outing("2024-05-05", miles: 26)]
        let page = RunsAndWalksPage(outings + old, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(page.longest == 6 * mile)
        #expect(RunsAndWalksPage(old, kind: .all, unit: .mi, today: "2026-12-22").longest == 26 * mile)
    }

    @Test("a full bar is a whole day, so two on one day count together")
    func longestDay() {
        let twice = [outing("2026-12-21", miles: 4), outing("2026-12-21", miles: 3, walk: true)]
        let page = RunsAndWalksPage(outings + twice, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(abs(page.longest - 10 * mile) < 1)
        #expect(page.weeks[0].days.map(\.outings.count) == [1, 3])
    }

    @Test("a tapped week with nothing in it goes to the one before, or the oldest")
    func tapped() {
        let page = RunsAndWalksPage(outings, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(page.week(tapped: "2026-12-14") == "2026-12-14")
        #expect(page.week(tapped: "2026-12-07") == "2026-11-30")
        #expect(page.week(tapped: "2026-10-05") == "2026-11-30")
    }

    @Test("a run names the records it still holds, and the only one names none")
    func held() {
        let page = RunsAndWalksPage(outings, kind: .runs, unit: .mi, today: "2026-12-22")
        #expect(page.held(by: outings[0], unit: .mi).map(\.title) == ["Fastest mile", "Fastest 5K", "Longest run"])
        #expect(page.held(by: outings[0], unit: .mi).filter(\.isSplit).map(\.title) == ["Fastest mile"])
        #expect(page.held(by: outings[2], unit: .mi).isEmpty)
        let alone = RunsAndWalksPage([outings[0]], kind: .runs, unit: .mi, today: "2026-12-22")
        #expect(alone.held(by: outings[0], unit: .mi).isEmpty)
    }
}
