import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The leaderboard's three months")
struct QuarterWeeksTests {
    @Test("before the week is known there are no months")
    func unknown() {
        #expect(QuarterWeeks.months(monday: "").isEmpty)
    }

    @Test("a month is named over the week its first falls in")
    func months() {
        // The first week, from September 28, holds October 1.
        #expect(QuarterWeeks.months(monday: "2026-12-21").map(\.week) == [0, 4, 9])
    }

    @Test("a month with no room for its name goes unnamed")
    func crowdedMonths() {
        // One week of October, then November; the last week starts January.
        let months = QuarterWeeks.months(monday: "2027-01-18").map(\.week)
        #expect(zip(months, months.dropFirst()).allSatisfy { $1 - $0 >= 2 })
        #expect(months.last.map { $0 <= QuarterWeeks.count - 2 } == true)
    }
}
