import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("This week's bar and trail")
struct FriendsWeekTests {
    private let monday = "2026-12-21"

    private func person(_ id: String, _ name: String, planned: Int?, since: TimeInterval = 0) -> FriendRecord {
        FriendRecord(
            athleteID: id, displayName: name, me: id == "me",
            friendsSince: id == "me" ? nil : Date(timeIntervalSince1970: since),
            week: planned.map { FriendWeekRecord(trained: 0, planned: $0) })
    }

    private func tab(_ week: WeekTogetherRecord?, latest: [FriendWorkoutRecord] = []) -> FriendsTabRecord {
        FriendsTabRecord(
            people: [
                person("me", "Sam", planned: 3), person("m", "Maya Okafor", planned: 3, since: 200),
                person("r", "Riley Chen", planned: 4, since: 100),
            ], latest: latest, week: week, strength: [])
    }

    private func walk() -> FriendWorkoutRecord {
        FriendWorkoutRecord(
            sessionID: "ses_1", athleteID: "m", displayName: "Maya Okafor", name: "Walk", localDate: "2026-12-12",
            minutes: 40, metres: 4000, lifts: [], cheeredBy: [], cheered: false)
    }

    @Test("a bar each as long as their own plan, the lifter first with their newest plate from the phone")
    func bars() throws {
        let week = FriendsWeek(
            tab: tab(
                .init(
                    from: monday, planned: 10,
                    plates: [.init(athleteID: "r", localDate: "2026-12-21", newBest: true)], distances: [])),
            own: OwnWeek(days: ["2026-12-22"], names: ["2026-12-22": "Upper"]), monday: monday)
        #expect(week.bars.map(\.id) == ["me", "r", "m"])
        #expect(week.bars.map(\.name) == ["You", "Riley", "Maya"])
        #expect(week.bars.map(\.count) == ["1 of 3", "1 of 4", "0 of 3"])
        let riley = try #require(week.bar(of: "r"))
        #expect(riley.plates == [.init(color: .red, name: "Riley", gold: true)])
        let now = try #require(LocalDate.date(from: "2026-12-22"))
        #expect(week.bars.first?.lastWorkout(now: now) == ["Upper", "Today"])
        #expect(week.colors["m"] == .yellow, "colours go by when a friend was added, not by the tab's order")
        #expect(week.showsBar && !week.showsTrail)
        #expect(week.spoken == "Workouts this week: You 1 of 3, Riley 1 of 4, Maya 0 of 3.")
    }

    @Test("whoever trained last is next to the lifter, and only three are read out on Today")
    func lastFirst() {
        var tab = tab(
            .init(
                from: monday, planned: 13,
                plates: [
                    .init(athleteID: "r", localDate: "2026-12-21"), .init(athleteID: "m", localDate: "2026-12-22"),
                ], distances: []))
        tab.people.append(person("t", "Theo Lind", planned: 3, since: 300))
        let week = FriendsWeek(tab: tab, own: OwnWeek(), monday: monday)
        #expect(week.bars.map(\.id) == ["me", "m", "r", "t"])
        #expect(week.friends.map(\.id) == ["m", "r", "t"])
        #expect(week.spoken == "Workouts this week: You 0 of 3, Maya 1 of 3, Riley 1 of 4.")
    }

    @Test("the trail has everyone who went out, and the lifter at the start")
    func trail() {
        let week = FriendsWeek(
            tab: tab(.init(from: monday, planned: 10, plates: [], distances: [.init(athleteID: "m", metres: 8000)])),
            own: OwnWeek(), monday: monday)
        #expect(week.showsTrail)
        #expect(week.walkers == [.init(id: "m", metres: 8000), .init(id: "me", metres: 0)])
        #expect(week.metres == 8000)
    }

    @Test("a group that walks keeps its trail on Monday, and one that only walks has no bars")
    func walkers() {
        let quiet = WeekTogetherRecord(from: "2026-12-14", planned: 10, plates: [], distances: [])
        #expect(FriendsWeek(tab: tab(quiet, latest: [walk()]), own: OwnWeek(), monday: monday).showsTrail)
        #expect(!FriendsWeek(tab: tab(quiet), own: OwnWeek(), monday: monday).showsTrail)
        let unplanned = WeekTogetherRecord(from: monday, planned: 0, plates: [], distances: [])
        let week = FriendsWeek(tab: tab(unplanned), own: OwnWeek(), monday: monday)
        #expect(!week.showsBar && week.showsTrail)
    }

    @Test("a lifter who hides their days has no bar and isn't on the trail")
    func hidden() {
        let shared = WeekTogetherRecord(
            from: monday, planned: 7, plates: [], distances: [.init(athleteID: "m", metres: 8000)])
        let week = FriendsWeek(
            tab: tab(shared), own: OwnWeek(days: ["2026-12-22"], metres: 900), monday: monday, sharesDays: false)
        #expect(week.bar(of: "me") == nil)
        #expect(week.walkers.map(\.id) == ["m"])
    }

    @Test("a copy saved before the bar shows neither picture")
    func oldCopy() {
        let week = FriendsWeek(tab: tab(nil), own: OwnWeek(days: ["2026-12-22"]), monday: monday)
        #expect(!week.showsBar && !week.showsTrail)
    }
}
