import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Three months in dots")
struct DotWeeksTests {
    @Test("a day falls in its own week, once, and one before the 13 weeks is left out")
    func weeks() {
        let dots = DotWeeks(
            days: ["2026-12-27", "2026-12-21", "2026-12-21", "2026-12-20", "2026-09-28", "2026-09-27", "2026-12-28"],
            monday: "2026-12-21")
        #expect(dots.weeks == [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2])
        #expect(dots.total == 4)
    }

    @Test("before the week is known there are no dots")
    func unknown() {
        #expect(DotWeeks(days: ["2026-12-21"], monday: "").total == 0)
        #expect(DotWeeks.months(monday: "").isEmpty)
    }

    @Test("someone who hides their days has no dots")
    func hidden() {
        let riley = FriendRecord(
            athleteID: "r", displayName: "Riley", me: false, friendsSince: nil, week: .init(trained: 1, planned: 3))
        let theo = FriendRecord(athleteID: "t", displayName: "Theo", me: false, friendsSince: nil, week: nil)
        #expect(Set(DotWeeks.all([riley, theo], monday: "2026-12-21").keys) == ["r"])
    }

    @Test("a month is named over the week its first falls in")
    func months() {
        // The first week, from September 28, holds October 1.
        #expect(DotWeeks.months(monday: "2026-12-21").map(\.week) == [0, 4, 9])
    }

    @Test("a month with no room for its name goes unnamed")
    func crowdedMonths() {
        // One week of October, then November; the last week starts January.
        let months = DotWeeks.months(monday: "2027-01-18").map(\.week)
        #expect(zip(months, months.dropFirst()).allSatisfy { $1 - $0 >= 2 })
        #expect(months.last.map { $0 <= DotWeeks.count - 2 } == true)
    }
}
