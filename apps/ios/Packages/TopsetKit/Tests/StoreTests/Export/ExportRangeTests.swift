import Foundation
import Testing

@testable import Store

@Suite("Export ranges")
struct ExportRangeTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt
        return calendar
    }()

    func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }

    func start(_ year: Int, _ month: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast
    }

    @Test("Presets cover whole calendar months around today")
    func presets() {
        let now = day(2026, 12, 13)
        let range = { (preset: ExportRange) in preset.interval(now: now, calendar: calendar) }
        #expect(range(.thisMonth) == DateInterval(start: start(2026, 12), end: start(2027, 1)))
        #expect(range(.lastMonth) == DateInterval(start: start(2026, 11), end: start(2026, 12)))
        #expect(range(.lastThreeMonths) == DateInterval(start: start(2026, 10), end: start(2027, 1)))
        #expect(range(.thisYear) == DateInterval(start: start(2026, 1), end: start(2027, 1)))
        #expect(range(.allTime) == nil)
    }

    @Test("Last month in January is December of the year before")
    func acrossYears() {
        let range = ExportRange.lastMonth.interval(now: day(2027, 1, 4), calendar: calendar)
        #expect(range == DateInterval(start: start(2026, 12), end: start(2027, 1)))
    }

    @Test("Custom months run from the 1st of From through the end of Through, in either order")
    func months() {
        let forward = ExportRange.months.interval(
            now: day(2026, 12, 13), from: day(2026, 9, 20), through: day(2026, 12, 2), calendar: calendar)
        #expect(forward == DateInterval(start: start(2026, 9), end: start(2027, 1)))
        let backward = ExportRange.months.interval(
            now: day(2026, 12, 13), from: day(2026, 12, 2), through: day(2026, 9, 20), calendar: calendar)
        #expect(backward == forward)
        let one = ExportRange.months.interval(
            now: day(2026, 12, 13), from: day(2026, 3, 9), through: day(2026, 3, 30), calendar: calendar)
        #expect(one == DateInterval(start: start(2026, 3), end: start(2026, 4)))
    }
}
