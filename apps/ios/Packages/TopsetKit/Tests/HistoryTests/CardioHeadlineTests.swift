import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("The number in Cardio's sky")
struct CardioHeadlineTests {
    private let now = CardioSamples.now

    private func headline(_ runs: [RunSummary], _ span: CardioSpan, _ measure: CardioMeasure = .time) -> CardioHeadline?
    {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        let first = runs.last?.localDate ?? "2026-12-24"
        return CardioHeadline(
            runs, measure: measure, in: CardioBuckets(span, today: "2026-12-24", first: first), now: now)
    }

    @Test("this week against last week")
    func week() {
        let line = headline([.run("2026-12-21", miles: 3), .run("2026-12-15", miles: 3, minutes: 45)], .week)
        #expect(line?.number == "30" && line?.unit == "min")
        #expect(line?.name == "This week" && line?.before == "45 last week")
    }

    @Test("a long year reads in hours, and so does the one before it")
    func hours() {
        let line = headline(
            [
                .run("2026-06-01", miles: 3, minutes: 700), .run("2026-12-21", miles: 3, minutes: 500),
                .run("2025-06-01", miles: 3, minutes: 480),
            ], .year)
        #expect(line?.number == "20" && line?.unit == "hours")
        #expect(line?.name == "Last 12 months" && line?.before == "8 the year before")
    }

    @Test("a quiet week shows the last one there was, never zero")
    func quiet() {
        let line = headline([.walk("2026-12-18", miles: 2.4), .walk("2026-12-01", miles: 1)], .week, .distance(.long))
        #expect(line?.number == "2.4" && line?.name == "Fri, Dec 18" && line?.before == nil)
        #expect(headline([], .week) == nil)
    }

    @Test("all of it says since when")
    func all() {
        #expect(headline([.run("2026-03-02", miles: 3)], .all)?.name == "Since Mar 2026")
    }
}
