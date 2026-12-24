import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Program days up next, with the week's changes")
struct ProgramCalendarUpNextTests {
    private let calendar = Calendar.current
    private let days = [("a", Weekday.mon), ("b", .wed), ("c", .fri)].map {
        ProgramDay(dayKey: $0.0, name: $0.0.capitalized, weekday: $0.1, prescriptions: [])
    }

    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .distantPast
    }

    private func change(_ key: String, _ kind: DatedChange.Kind) -> DatedChange {
        DatedChange(week: 1, dayKey: key, name: key, plannedOn: nil, kind: kind, summary: "")
    }

    /// The day due next from a date in week 1, Monday 14 to Sunday 20 December.
    private func next(from day: Int, _ changes: [DatedChange]) throws -> (key: String, date: Date)? {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        return program.upNext(
            days, log: ProgramLog(programID: "prg", logged: []), from: date(day), changes: changes
        ).map { (key: $0.day.dayKey, date: $0.date) }
    }

    @Test("rest days are passed over, into next week when the rest of this one is off")
    func rest() throws {
        #expect(try next(from: 16, [])?.key == "b")
        #expect(try next(from: 16, [change("b", .rest)])?.key == "c")
        let monday = try next(from: 16, [change("b", .rest), change("c", .rest)])
        #expect(monday?.key == "a")
        #expect(monday?.date == calendar.startOfDay(for: date(21)))
    }

    @Test("a moved day is due on its new date, earlier or later")
    func moved() throws {
        let later = change("b", .moved(calendar.startOfDay(for: date(17))))
        #expect(try next(from: 16, [later])?.date == calendar.startOfDay(for: date(17)))
        let earlier = change("c", .moved(calendar.startOfDay(for: date(15))))
        #expect(try next(from: 15, [earlier])?.key == "c")
        #expect(try next(from: 18, [earlier])?.key == "a")
    }

    @Test("a lighter day keeps its date")
    func lighter() throws {
        #expect(try next(from: 16, [change("b", .changed)])?.key == "b")
    }
}
