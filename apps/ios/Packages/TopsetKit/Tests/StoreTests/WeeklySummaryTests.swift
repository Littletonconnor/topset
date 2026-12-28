import Foundation
import Testing

@testable import Store

@Suite("When your week is offered")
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
}
