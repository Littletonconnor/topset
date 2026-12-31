import Foundation
import Testing

@testable import DesignSystem
@testable import Friends

@MainActor
@Suite("Four weeks of a friend's training")
struct FriendWeeksTests {
    /// A Thursday.
    private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 9)) ?? .now

    private func weeks(_ days: [String]) -> FriendWeeks? { FriendWeeks(days: days, color: .green, now: now) }

    @Test("the last four weeks are a shelf each, Monday first, with a kettlebell on each day trained")
    func recent() throws {
        let weeks = try #require(
            weeks(["2026-12-22", "2026-11-30", "2026-12-06", "2026-12-22", "2026-11-29", "2026-12-25"]))
        #expect(weeks.rack.shelves.map(\.id) == ["2026-11-30", "2026-12-07", "2026-12-14", "2026-12-21"])
        #expect(
            weeks.rack.shelves.map(\.trained) == [[0, 6], [], [], [1, 3]],
            "tomorrow, for a friend further east, is under today, and the day before the rack starts isn't on it")
        #expect(weeks.total == 4)
        #expect(weeks.awaySince == nil)
        #expect(weeks.rack.now == .date(24))
    }

    @Test("the month is named on the first date and where a new month starts")
    func months() throws {
        let weeks = try #require(weeks(["2026-12-22"]))
        guard case .dates(let dates, let names) = weeks.rack.shelves[0].front else {
            Issue.record("a shelf without dates")
            return
        }
        #expect(dates == [30, 1, 2, 3, 4, 5, 6])
        #expect(names == [0: "Nov 30", 1: "Dec 1"])
        #expect(weeks.rack.spoken == "Trained on Dec 22")
    }

    @Test("someone who has been away shows the four weeks up to their last workout, and when that was")
    func away() throws {
        let weeks = try #require(weeks(["2026-11-12", "2026-11-09", "2026-10-19"]))
        #expect(weeks.rack.shelves.map(\.id) == ["2026-10-19", "2026-10-26", "2026-11-02", "2026-11-09"])
        #expect(weeks.awaySince == "Nov 12")
        #expect(weeks.rack.now == .none, "today isn't on it")
        #expect(self.weeks(["2026-11-30"])?.awaySince == nil, "the first day on the rack is recent")
    }

    @Test("no workouts, no rack")
    func none() { #expect(weeks([]) == nil) }
}
