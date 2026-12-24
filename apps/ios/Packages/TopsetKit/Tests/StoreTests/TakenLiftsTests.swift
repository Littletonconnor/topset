import Foundation
import Testing

@testable import Store

@Suite("Lifts often taken")
struct TakenLiftsTests {
    private let defaults: UserDefaults
    private let calendar: Calendar

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "taken-\(UUID().uuidString)"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        self.calendar = calendar
    }

    /// Monday 7 December 2026 and the days after it.
    private func day(_ day: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 18)))
    }

    private func often(on day: Int) throws -> Set<String> {
        TakenLifts.often(on: try self.day(day), calendar: calendar, in: defaults)
    }

    @Test("two swaps on the same weekday make a lift often taken that day, and only that day")
    func twice() throws {
        TakenLifts.note("leg-press", at: try day(7), calendar: calendar, in: defaults)
        #expect(try often(on: 14).isEmpty)
        TakenLifts.note("leg-press", at: try day(14), calendar: calendar, in: defaults)
        #expect(try often(on: 21) == ["leg-press"])
        #expect(try often(on: 22).isEmpty)
    }

    @Test("a second swap the same day counts once, and today's own swap isn't news")
    func sameDay() throws {
        TakenLifts.note("leg-press", at: try day(7), calendar: calendar, in: defaults)
        TakenLifts.note("leg-press", at: try day(7), calendar: calendar, in: defaults)
        #expect(try often(on: 14).isEmpty)
        TakenLifts.note("leg-press", at: try day(14), calendar: calendar, in: defaults)
        #expect(try often(on: 14).isEmpty)
    }

    @Test("after four quiet weeks it is forgotten")
    func old() throws {
        TakenLifts.note("leg-press", at: try day(7), calendar: calendar, in: defaults)
        TakenLifts.note("leg-press", at: try day(14), calendar: calendar, in: defaults)
        #expect(try often(on: 7 + 35).isEmpty)
    }
}
