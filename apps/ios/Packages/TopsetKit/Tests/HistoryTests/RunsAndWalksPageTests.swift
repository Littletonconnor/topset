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

    @Test("two on one day are one row and one day out")
    func sameDay() {
        let twice = [outing("2026-12-21", miles: 4), outing("2026-12-21", miles: 3, walk: true)]
        let page = RunsAndWalksPage(outings + twice, kind: .all, unit: .mi, today: "2026-12-22")
        #expect(page.weeks[0].days.map(\.outings.count) == [1, 3])
        #expect(page.daysThisWeek == 2)
        #expect(RunsAndWalksPage(outings, kind: .all, unit: .mi, today: "2026-12-29").daysThisWeek == 0)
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
