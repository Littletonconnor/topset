import Foundation
import Testing

@testable import Store

@Suite("Weekly summary")
@MainActor
struct WeeklySummaryTests {
    private func day(_ text: String) -> Date {
        var calendar = Calendar.iso
        calendar.timeZone = .current
        let parts = text.split(separator: "-").compactMap { Int($0) }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
            ?? .distantPast
    }

    @Test("offered from the third calendar week, never in the first two")
    func pastTwoWeeks() {
        // Wednesday 2 Dec 2026 starts week one (Monday 30 Nov).
        let first = day("2026-12-02")
        #expect(!WeeklySummary.pastTwoWeeks(first: first, now: day("2026-12-06")))
        #expect(!WeeklySummary.pastTwoWeeks(first: first, now: day("2026-12-13")))
        #expect(WeeklySummary.pastTwoWeeks(first: first, now: day("2026-12-14")))
    }

    @Test("comes on this week's own Sunday at 6 PM, and not a week late once that has passed")
    func due() throws {
        let sunday = day("2026-12-13")
        let evening = sunday.addingTimeInterval(6 * 3_600)
        #expect(WeeklySummary.due(now: day("2026-12-09")) == evening)
        #expect(WeeklySummary.due(now: sunday) == evening)
        #expect(WeeklySummary.due(now: evening) == nil)
        #expect(WeeklySummary.due(now: day("2026-12-14")) == day("2026-12-20").addingTimeInterval(6 * 3_600))
    }
}
