import Contracts
import Foundation
import Testing

@testable import Store

@Suite("A program's days from its start date")
struct ProgramSpecStartTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    @Test(
        "day 1 is the first day trained from the start date",
        arguments: [
            (28, [Weekday.mon, .tue, .thu, .fri]), (29, [.tue, .thu, .fri, .mon]), (30, [.thu, .fri, .mon, .tue]),
            (27, [.mon, .tue, .thu, .fri]),
        ])
    func dayOne(date: Int, weekdays: [Weekday]) throws {
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: date)))
        let day = ProgramDay(dayKey: "a", name: "A", weekday: nil, prescriptions: [])
        let plan = ProgramSpec(
            name: "Four", goal: "muscle", weeks: 6, deload: nil, progression: .double(),
            days: Array(repeating: day, count: 4))
        let lined = plan.linedUp(on: [.mon, .tue, .thu, .fri], from: start, calendar: calendar)
        #expect(lined.days.map(\.weekday) == weekdays)
    }
}
