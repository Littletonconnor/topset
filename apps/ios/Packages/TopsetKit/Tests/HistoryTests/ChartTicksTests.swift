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

    func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
            ?? .distantPast
    }

    @Test("two walks a day apart span both whole days, one label under each day")
    func twoDays() {
        let points = at(2026, 12, 20, 17, 40)...at(2026, 12, 21, 7, 50)
        #expect(ChartTicks.isFewDays(points))
        let days = ChartTicks.wholeDays(points, calendar: calendar)
        #expect(days == date(2026, 12, 20)...date(2026, 12, 22))
        #expect(ChartTicks.days(in: days, calendar: calendar) == [at(2026, 12, 20, 12), at(2026, 12, 21, 12)])
    }

    @Test("two weeks of days get at most four labels, at noon, none against the right edge")
    func fewDays() {
        let days = ChartTicks.wholeDays(at(2026, 12, 1, 9)...at(2026, 12, 13, 18), calendar: calendar)
        let ticks = ChartTicks.days(in: days, calendar: calendar)
        #expect(!ticks.isEmpty)
        #expect(ticks.count <= ChartTicks.most)
        #expect(ticks.allSatisfy { calendar.component(.hour, from: $0) == 12 })
        #expect(ticks.allSatisfy { $0 < at(2026, 12, 13, 12) })
        #expect(!ChartTicks.isFewDays(date(2026, 11, 18)...date(2026, 12, 18)))
    }

    @Test("a time axis steps by whole minutes: 17:10 to 19:46 reads 17:00, 18:00, 19:00, 20:00")
    func times() {
        #expect(ChartTicks.timeStep(1007...1209) == 60)
        #expect(ChartTicks.timeStep(300...330) == 15)
        #expect(ChartTicks.timeStep(1200...2400) == 300)
        #expect(ChartTicks.timeStep(0...100_000) == 3600)
    }
}
