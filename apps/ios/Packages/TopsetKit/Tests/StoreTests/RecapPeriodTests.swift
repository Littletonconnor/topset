import Foundation
import Testing

@testable import Store

@Suite("Recap periods")
struct RecapPeriodTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: .iso, year: year, month: month, day: day).date ?? .distantPast
    }

    @Test("a month or year starts on its first day, ends where the next starts and names itself")
    func bounds() {
        let month = RecapPeriod.month(of: date(2026, 12, 18))
        #expect(month == .month(date(2026, 12, 1)))
        #expect(month.interval().end == date(2027, 1, 1))
        #expect(month.previousStart() == date(2026, 11, 1))
        #expect(month.key() == "2026-12")
        let year = RecapPeriod.year(of: date(2026, 12, 18))
        #expect(year.interval() == DateInterval(start: date(2026, 1, 1), end: date(2027, 1, 1)))
        #expect(year.previousStart() == date(2025, 1, 1))
        #expect(year.key() == "2026")
    }
}
