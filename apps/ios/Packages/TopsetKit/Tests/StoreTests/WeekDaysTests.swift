import Foundation
import Testing

@testable import Store

@MainActor
@Suite("Week days")
struct WeekDaysTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .gmt
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .distantPast
    }

    @Test("the week starts on the calendar's first weekday and marks today")
    func week() {
        let week = WeekDays(containing: date(11), calendar: calendar)
        #expect(week.days.map(\.number) == [7, 8, 9, 10, 11, 12, 13])
        #expect(week.days.map(\.letter) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(week.days.filter(\.isToday).map(\.number) == [11])
    }

    @Test("days with a finished workout are marked trained")
    func trained() {
        let week = WeekDays(containing: date(11), trainedOn: ["2026-12-08", "2026-12-10"], calendar: calendar)
        #expect(week.days.filter(\.trained).map(\.number) == [8, 10])
    }
}
