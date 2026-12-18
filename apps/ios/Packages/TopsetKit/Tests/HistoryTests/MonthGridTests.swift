import Foundation
import Testing

@testable import History

@MainActor
@Suite("Month grid")
struct MonthGridTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .gmt
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private func date(_ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12)) ?? .distantPast
    }

    @Test("December 2026 starts on a Tuesday, one blank after Monday")
    func december() {
        let grid = MonthGrid(month: date(12, 11), calendar: calendar)
        #expect(grid.weekdayLetters == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(grid.cells.prefix(2).map(\.number) == [nil, 1])
        #expect(grid.cells.count == 1 + 31)
        #expect(grid.cells.last?.key == "2026-12-31")
        #expect(grid.trailingBlanks == 10)
    }

    @Test("Every month fills six weeks, so months side by side are one height")
    func sixWeeks() {
        for month in 1...12 {
            let grid = MonthGrid(month: date(month, 1), calendar: calendar)
            #expect(grid.cells.count + grid.trailingBlanks == 42)
        }
    }

    @Test("History pages from the first workout's month to this one")
    func months() {
        let months = HistoryMonths.list(from: date(10, 9), to: date(12, 11), calendar: calendar)
        #expect(months.count == 3)
        #expect(months.first == HistoryMonths.start(of: date(10, 1), calendar: calendar))
        #expect(months.last == HistoryMonths.start(of: date(12, 11), calendar: calendar))
    }

    @Test("With no workouts, or one dated ahead, History shows just this month")
    func oneMonth() {
        #expect(HistoryMonths.list(from: nil, to: date(12, 11), calendar: calendar).count == 1)
        #expect(HistoryMonths.list(from: date(12, 30), to: date(12, 11), calendar: calendar).count == 1)
    }
}
