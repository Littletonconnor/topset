import Foundation
import Testing

@testable import History

@MainActor
@Suite("A lift's workouts by month")
struct SessionMonthTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 9)))
    }

    @Test("each month has its name once, the latest first, with the year for another one")
    func months() throws {
        let rows = try [date(2026, 12, 28), date(2026, 12, 7), date(2026, 11, 9), date(2025, 12, 1)].map {
            SessionRows.Row(id: "\($0)", date: $0, line: nil, change: nil, weeksOff: nil)
        }
        let now = try date(2026, 12, 28)
        let months = SessionMonth.months(rows, since: .distantPast, now: now)
        #expect(months.map(\.title) == ["December", "November", "December 2025"])
        #expect(months.map(\.rows.count) == [2, 1, 1])
        let start = try date(2026, 11, 20)
        #expect(SessionMonth.months(rows, since: start, now: now).map(\.title) == ["December"])
    }
}
