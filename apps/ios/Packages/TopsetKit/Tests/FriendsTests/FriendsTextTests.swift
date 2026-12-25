import Contracts
import Foundation
import Testing
import Training

@testable import Friends

@Suite("Friends wording")
struct FriendsTextTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .current
        return calendar
    }()

    /// Noon on 19 Dec 2026 in Los Angeles.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12)) ?? .now
    }

    @Test("a week reads against the lifter's own plan, or as days alone without one")
    func week() {
        #expect(FriendsText.week(FriendWeekRecord(trained: 3, planned: 4)) == "3 of 4 days")
        #expect(FriendsText.week(FriendWeekRecord(trained: 1, planned: nil)) == "1 day")
        #expect(FriendsText.week(FriendWeekRecord(trained: 5, planned: 0)) == "5 days")
        #expect(FriendsText.week(nil) == nil)
    }

    @Test("a level reads as its name, and a missing one as No level yet")
    func level() {
        #expect(FriendsText.level("intermediate") == "Intermediate")
        #expect(FriendsText.level(nil) == "No level yet")
        #expect(FriendsText.level("legend") == "No level yet")
    }

    @Test("a workout's day reads Today, Yesterday, or the date")
    func day() {
        #expect(FriendsText.day("2026-12-19", now: now, calendar: calendar) == "Today")
        #expect(FriendsText.day("2026-12-18", now: now, calendar: calendar) == "Yesterday")
        #expect(FriendsText.day("2026-12-12", now: now, calendar: calendar) != "2026-12-12")
    }

    @Test("a list of friends names up to three people, then counts the rest")
    func everyone() {
        #expect(FriendsText.everyone([]) == nil)
        #expect(FriendsText.everyone(["Alex"]) == "Alex")
        #expect(FriendsText.everyone(["Alex", "Maya"]) == "Alex and Maya")
        #expect(FriendsText.everyone(["Alex", "Maya", "Jordan"]) == "Alex, Maya and Jordan")
        #expect(FriendsText.everyone(["Alex", "Maya", "Jordan", "Jo"]) == "Alex, Maya and 2 others")
    }

    @Test("a distance reads to the tenth, and whole once it is long")
    func distance() {
        #expect(FriendsText.distance(4989, unit: .pounds) == "3.1 mi")
        #expect(FriendsText.distance(37_000, unit: .pounds) == "23 mi")
        #expect(FriendsText.distance(0, unit: .pounds) == "0 mi")
        #expect(FriendsText.distance(5000, unit: .kilograms) == "5 km")
        #expect(FriendsText.distance(37_000, tenths: true, unit: .pounds) == "23 mi")
        #expect(FriendsText.distance(38_000, tenths: true, unit: .pounds) == "23.6 mi")
    }

    @Test("a gap is between the distances as they are written")
    func gap() {
        // 3.16 and 6.44 mi, written 3.2 and 6.4: 3.28 mi apart, but 3.2 on the screen.
        let gap = FriendsText.gap(10_364, past: 5086, unit: .pounds)
        #expect(FriendsText.distance(gap, unit: .pounds) == "3.2 mi")
        #expect(FriendsText.gap(5086, past: 5150, unit: .pounds) == 0)
    }
}
