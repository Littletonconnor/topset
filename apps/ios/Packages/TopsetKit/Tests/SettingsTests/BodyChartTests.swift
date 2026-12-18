import Contracts
import Foundation
import Testing

@testable import Settings
@testable import Store

@MainActor
@Suite("Body's chart and entries")
struct BodyChartTests {
    private let now = Date(timeIntervalSince1970: 1_797_100_000)

    /// One weigh-in `back` days ago, newest first like `BodyQuery.days`.
    private func days(_ backs: [Int], value: Double = 190) -> [BodyQuery.Day] {
        backs.sorted().map { back in
            let date = now.addingTimeInterval(-Double(back) * 86_400)
            return BodyQuery.Day(
                localDate: LocalDate.string(for: date), value: value, measuredAt: date, isManual: true,
                externalID: "manual:bodyweight_lb:\(back)")
        }
    }

    @Test("offers only the spans that draw something different")
    func spans() {
        #expect(BodyChart.spans(days([0, 3, 10]), now: now) == [.month])
        #expect(BodyChart.spans(days([0, 45]), now: now) == [.month, .quarter])
        #expect(BodyChart.spans(days([0, 1, 320]), now: now) == [.month, .quarter, .year])
        #expect(BodyChart.spans(days([0, 400]), now: now) == [.month, .quarter, .year, .all])
    }

    @Test("opens on the shortest span that shows a trend, not two dots")
    func defaultSpan() {
        #expect(BodyChart.defaultSpan(days([0, 1, 320]), now: now) == .year)
        #expect(BodyChart.defaultSpan(days([0, 1, 5, 60]), now: now) == .quarter)
        #expect(BodyChart.defaultSpan(days([0, 1]), now: now) == .month)
    }

    @Test("falls back to an offered span once old entries are deleted")
    func shownAfterDelete() {
        let year = days([0, 1, 320])
        let short = days([0, 1])
        #expect(BodyChart.shown(.year, offered: BodyChart.spans(year, now: now), days: year, now: now) == .year)
        #expect(BodyChart.shown(.year, offered: BodyChart.spans(short, now: now), days: short, now: now) == .month)
    }

    @Test("a steady weight sits mid-chart on whole-number ticks")
    func steadyDomain() {
        let points = BodyChart.points(days([0, 1]), kind: .bodyweightLb, span: .month, now: now)
        let domain = BodyChart.domain(points)
        #expect(domain.upperBound - domain.lowerBound >= 4)
        #expect(BodyChart.yTicks(domain).allSatisfy { $0 == $0.rounded() })
    }

    @Test("groups entries by month, newest first")
    func months() {
        let months = MeasurementScreen.months(days([0, 1, 60]), now: now)
        #expect(months.count == 2)
        #expect(months.first?.days.count == 2)
    }
}
