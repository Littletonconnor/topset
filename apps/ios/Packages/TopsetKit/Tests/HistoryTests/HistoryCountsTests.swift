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

    @Test("the week counts days trained from Monday, two workouts on one day once")
    func counts() {
        let starts = [
            date(2026, 12, 12), date(2026, 12, 12), date(2026, 12, 7),  // this week, Monday Dec 7 on
            date(2026, 12, 4), date(2025, 12, 31),  // before it
        ]
        #expect(HistoryCounts.week(starts, now: date(2026, 12, 12), calendar: calendar) == 2)
    }

    @Test("a week that starts in the old year is still one week")
    func newYear() {
        let starts = [date(2026, 12, 28), date(2027, 1, 1)]
        #expect(HistoryCounts.week(starts, now: date(2027, 1, 1), calendar: calendar) == 2)
    }
}
