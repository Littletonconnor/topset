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
        #expect(page.weeks[0].outings.map(\.localDate) == ["2026-12-22", "2026-12-21"])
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

    @Test("a tapped week with nothing in it goes to the one before, or the oldest")
    func tapped() {
        let page = RunsAndWalksPage(outings, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(page.week(tapped: "2026-12-14") == "2026-12-14")
        #expect(page.week(tapped: "2026-12-07") == "2026-11-30")
        #expect(page.week(tapped: "2026-10-05") == "2026-11-30")
    }

    @Test("a run stands beside the latest ten, or the ten that end with it")
    func beside() {
        let runs = (1...14).map { outing("2026-11-\($0 < 10 ? "0" : "")\($0)", miles: 1) }
        let walk = outing("2026-11-20", miles: 1, walk: true)
        let page = RunsAndWalksPage(runs + [walk], kind: .runs, unit: .mi, today: "2026-12-22")
        #expect(page.beside(runs[13]).map(\.id) == runs[4...13].map(\.id))
        #expect(page.beside(runs[4]).map(\.id) == runs[4...13].map(\.id))
        #expect(page.beside(runs[2]).map(\.id) == runs[0...2].map(\.id))
        let alone = RunsAndWalksPage([runs[0], walk], kind: .runs, unit: .mi, today: "2026-12-22")
        #expect(alone.beside(runs[0]).isEmpty)
    }
}
