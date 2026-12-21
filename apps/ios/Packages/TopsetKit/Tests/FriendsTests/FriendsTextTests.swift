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

    @Test("with no level of their own, the lifter reads what it waits on: sex first, then a set and a body weight")
    func levelHint() {
        #expect(FriendsText.levelHint(sex: nil).hasPrefix("Set your sex in You › Profile"))
        #expect(FriendsText.levelHint(sex: "other").hasPrefix("Set your sex"))
        #expect(FriendsText.levelHint(sex: "male").hasPrefix("Your level shows after a set"))
    }

    @Test("only a gain of half a percent or more shows, rounded")
    func gain() {
        #expect(FriendsText.gain(6.4) == "6% in 12 weeks")
        #expect(FriendsText.gain(0.4) == nil)
        #expect(FriendsText.gain(-2) == nil)
        #expect(FriendsText.gain(nil) == nil)
    }

    @Test("a workout's day reads Today, Yesterday, or the date")
    func day() {
        #expect(
            FriendsText.meta(minutes: 52, localDate: "2026-12-19", now: now, calendar: calendar) == "52 min · Today")
        #expect(FriendsText.day("2026-12-18", now: now, calendar: calendar) == "Yesterday")
        #expect(FriendsText.meta(minutes: nil, localDate: "2026-12-18", now: now, calendar: calendar) == "Yesterday")
        #expect(FriendsText.day("2026-12-12", now: now, calendar: calendar) != "2026-12-12")
    }

    @Test("cheers name up to three people, the reader as You")
    func cheered() {
        let alex = CheererRecord(athleteID: "ath_a", displayName: "Alex Kim")
        let maya = CheererRecord(athleteID: "ath_m", displayName: "Maya")
        let you = CheererRecord(athleteID: "ath_me", displayName: "Sam")
        let jo = CheererRecord(athleteID: "ath_j", displayName: "Jordan")
        #expect(FriendsText.cheered([], meID: "ath_me") == nil)
        #expect(FriendsText.cheered([alex], meID: "ath_me") == "Alex cheered")
        #expect(FriendsText.cheered([alex, you], meID: "ath_me") == "Alex and You cheered")
        #expect(FriendsText.cheered([alex, maya, jo], meID: "ath_me") == "Alex, Maya and Jordan cheered")
        #expect(FriendsText.cheered([alex, maya, jo, you], meID: "ath_me") == "Alex, Maya and 2 others cheered")
    }

    @Test("a top set reads load × reps @ RPE in the reader's unit")
    func topSet() throws {
        let json = #"{"load_lb":245,"reps":6,"rpe":8}"#
        let top = try JSONDecoder().decode(FriendLiftRecord.TopSet.self, from: Data(json.utf8))
        #expect(FriendsText.topSet(top, unit: .pounds) == "245 lb × 6 @ 8")
        let noRPE = #"{"load_lb":245,"reps":6,"rpe":null}"#
        let plain = try JSONDecoder().decode(FriendLiftRecord.TopSet.self, from: Data(noRPE.utf8))
        #expect(FriendsText.topSet(plain, unit: .pounds) == "245 lb × 6")
    }

    @Test("the tab's links read a lift count and the newest workout")
    func moreCard() {
        #expect(FriendsText.liftCount(1) == "1 lift to compare")
        #expect(FriendsText.liftCount(6) == "6 lifts to compare")
        #expect(FriendsText.latestDetail(nil) == nil)
    }

    @Test("Home's Friends row reads the newest workout, else how many friends")
    func homeNews() throws {
        let people = """
            [{"athlete_id": "me", "display_name": "Sam", "me": true},
             {"athlete_id": "r", "display_name": "Riley Park", "me": false}]
            """
        let tab = try JSONDecoder().decode(
            FriendsTabRecord.self, from: Data(#"{"people": \#(people), "latest": [], "strength": []}"#.utf8))
        #expect(FriendsText.homeNews(tab) == "1 friend")
        #expect(FriendsText.homeNews(.empty) == "0 friends")
    }
}
