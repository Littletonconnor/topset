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
    }
}
