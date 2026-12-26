import Foundation
import Testing

@testable import History

@Suite("Chart ticks: date labels that never run off the edge")
struct ChartTicksTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }()

    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    @Test("a year gets at most four labels, each on the first of a month, none near the end")
    func year() {
        let ticks = ChartTicks.dates(in: date(2025, 12, 18)...date(2026, 12, 18), calendar: calendar)
        #expect(!ticks.isEmpty)
        #expect(ticks.count <= ChartTicks.most)
        #expect(ticks.allSatisfy { calendar.component(.day, from: $0) == 1 })
        #expect(ticks.allSatisfy { $0 >= date(2025, 12, 18) && $0 <= date(2026, 11, 12) })
    }

    @Test("a month gets weeks; an empty range gets none")
    func short() {
        let ticks = ChartTicks.dates(in: date(2026, 11, 18)...date(2026, 12, 18), calendar: calendar)
        #expect(!ticks.isEmpty)
        #expect(ticks.count <= ChartTicks.most)
        #expect(ChartTicks.dates(in: date(2026, 12, 18)...date(2026, 12, 18), calendar: calendar).isEmpty)
    }
}
