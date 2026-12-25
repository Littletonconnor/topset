import Foundation
import Store
import Testing

@testable import Friends

@Suite("A new challenge's first and last day")
struct ChallengeDatesTests {
    /// Friday 25 December 2026, in the afternoon.
    private func friday() throws -> Date {
        try #require(LocalDate.date(from: "2026-12-25")).addingTimeInterval(15 * 3600)
    }

    private func date(_ day: String) throws -> Date { try #require(LocalDate.date(from: day)) }

    @Test("opens on a full week from today, or four on one lift")
    func usual() throws {
        let week = ChallengeDates(now: try friday())
        #expect([week.startsOn, week.endsOn] == ["2026-12-25", "2026-12-31"])
        let lift = ChallengeDates.lift(now: try friday())
        #expect([lift.startsOn, lift.endsOn] == ["2026-12-25", "2027-01-21"])
    }

    @Test("moving the start keeps the length, and moving the end keeps the start")
    func moves() throws {
        var dates = ChallengeDates(now: try friday())
        dates.end(on: try date("2027-01-07"))
        #expect([dates.startsOn, dates.endsOn] == ["2026-12-25", "2027-01-07"])
        dates.start(on: try date("2027-01-01"))
        #expect([dates.startsOn, dates.endsOn] == ["2027-01-01", "2027-01-14"])
    }

    @Test("starts from this week's Monday and never ends before today")
    func early() throws {
        var dates = ChallengeDates(days: 1, now: try friday())
        let monday = try date("2026-12-21")
        #expect(dates.starts.lowerBound == monday)
        dates.start(on: monday)
        #expect([dates.startsOn, dates.endsOn] == ["2026-12-21", "2026-12-25"])
        dates.start(on: try date("2026-12-01"))
        #expect(dates.startsOn == "2026-12-21")
    }

    @Test("runs twelve weeks at most, and one lift two at least")
    func lengths() throws {
        var dates = ChallengeDates(now: try friday())
        dates.end(on: try date("2028-01-01"))
        #expect(dates.endsOn == "2027-03-18")
        var lift = ChallengeDates.lift(now: try friday())
        lift.end(on: try date("2026-12-26"))
        #expect(lift.endsOn == "2027-01-07")
    }
}
