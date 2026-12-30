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

    @Test("Every week has seven days, the same ones in the same order, and no two alike")
    func weeks() {
        for month in 1...12 {
            let grid = MonthGrid(month: date(month, 1), calendar: calendar)
            #expect(grid.weeks.allSatisfy { $0.days.count == 7 && Set($0.days.map(\.id)).count == 7 })
            #expect(Array(grid.weeks.flatMap(\.days).prefix(grid.cells.count)) == grid.cells)
        }
    }

    private func month(_ year: Int, _ month: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast
    }

    @Test("A lifter whose first workout is this month still pages a year each way")
    func newLifter() {
        for first in [nil, date(12, 3), date(12, 30)] {
            let months = HistoryMonths.list(from: first, around: date(12, 27), calendar: calendar)
            #expect(months.count == 25)
            #expect(months.first == month(2025, 12))
            #expect(months.contains(month(2026, 12)))
            #expect(months.last == month(2027, 12))
        }
    }

    @Test("Workouts older than a year keep every month back to the first")
    func longHistory() {
        let first = calendar.date(from: DateComponents(year: 2023, month: 5, day: 31)) ?? .distantPast
        let months = HistoryMonths.list(from: first, around: date(12, 31), calendar: calendar)
        #expect(months.first == month(2023, 5))
        #expect(months.last == month(2027, 12))
        #expect(months == months.sorted())
        #expect(Set(months).count == 43 + 1 + 12)
    }

    @Test("Months away count back to this one, across a year's end")
    func away() {
        let now = date(12, 27)
        #expect(HistoryMonths.away(month(2026, 12), from: now, calendar: calendar) == 0)
        #expect(HistoryMonths.away(month(2025, 11), from: now, calendar: calendar) == 13)
        #expect(HistoryMonths.away(month(2027, 1), from: now, calendar: calendar) == -1)
    }

    @Test("The pager opens on this month, wherever it falls in the row")
    func position() {
        #expect(HistoryMonths.position(of: 12, in: 25) == 0.5)
        #expect(HistoryMonths.position(of: 24, in: 25) == 1)
        #expect(HistoryMonths.position(of: 0, in: 1) == 0)
    }
}
