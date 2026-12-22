import Activities
import Foundation
import Testing

@testable import Widgets

struct WeekDotsTests {
    @Test func lettersFollowTheWeeksFirstDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7)))
        let week = WidgetSnapshot.Week(done: 0, target: nil, trained: [], start: monday)
        let letters = (0..<7).compactMap { WeekDots.letter($0, of: week, calendar: calendar) }
        #expect(letters.joined() == "MTWTFSS")
        #expect(WeekDots.letter(0, of: WidgetSnapshot.Week(done: 0, target: nil, trained: [])) == nil)
    }

    @Test func marksTodayInsideTheWeekOnly() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7)))
        let week = WidgetSnapshot.Week(done: 0, target: nil, trained: [], start: monday)
        let wednesday = monday.addingTimeInterval(2 * 86_400 + 3_600)
        #expect(WeekDots.todayIndex(week, now: wednesday, calendar: calendar) == 2)
        #expect(WeekDots.todayIndex(week, now: monday.addingTimeInterval(8 * 86_400), calendar: calendar) == nil)
        #expect(WeekDots.todayIndex(WidgetSnapshot.Week(done: 0, target: nil, trained: []), now: wednesday) == nil)
    }
}
