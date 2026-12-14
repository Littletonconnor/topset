import Foundation
import Testing

@testable import History

@MainActor
@Suite("History counts")
struct HistoryCountsTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9)) ?? .distantPast
    }

    @Test("week, month and year count days trained from today, two workouts on one day once")
    func counts() {
        let now = date(2026, 12, 12)
        let starts = [
            date(2026, 12, 12), date(2026, 12, 12), date(2026, 12, 7),  // this week, Monday Dec 7 on
            date(2026, 12, 4),  // last week, this month
            date(2026, 11, 30), date(2026, 3, 1),  // this year
            date(2025, 12, 31),  // last year
        ]
        let counts = HistoryCounts(starts, now: now, calendar: calendar)
        #expect(counts.week == 2)
        #expect(counts.month == 3)
        #expect(counts.year == 5)
    }

    @Test("the query reaches back to a week that starts in the old year")
    func interval() {
        let now = date(2027, 1, 1)  // a Friday; its week starts Monday Dec 28
        let interval = HistoryCounts.interval(now: now, calendar: calendar)
        #expect(interval.start == calendar.startOfDay(for: date(2026, 12, 28)))
        #expect(interval.end == calendar.startOfDay(for: date(2028, 1, 1)))
    }
}
