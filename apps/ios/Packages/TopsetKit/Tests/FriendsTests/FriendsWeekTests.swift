import DesignSystem
import Foundation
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

    @Test("a plate per workout in its owner's colour, and the lifter's newest one from the phone")
    func plates() {
        let week = FriendsWeek(
            tab: tab(
                .init(
                    from: monday, planned: 10,
                    plates: [.init(athleteID: "r", localDate: "2026-12-21", newBest: true)], distances: [])),
            own: OwnWeek(days: ["2026-12-22"]), monday: monday)
        #expect(
            week.plates == [
                .init(color: .red, name: "Riley", gold: true), .init(color: .blue, name: "Sam"),
            ])
        #expect(week.planned == 10)
        #expect(week.colors["m"] == .yellow, "colours go by when a friend was added, not by the tab's order")
        #expect(week.showsBar && !week.showsTrail)
        #expect(week.spoken == "2 of 10 workouts with friends this week.")
    }

    @Test("after a workout the lifter's own count leads, and a friend's workouts are only in the total")
    func countsMine() {
        let shared = WeekTogetherRecord(
            from: monday, planned: 10,
            plates: [
                .init(athleteID: "r", localDate: "2026-12-21"), .init(athleteID: "me", localDate: "2026-12-21"),
                .init(athleteID: "r", localDate: "2026-12-22"),
            ], distances: [])
        let week = FriendsWeek(
            tab: tab(shared), own: OwnWeek(days: ["2026-12-21", "2026-12-23"]), monday: monday)
        #expect(week.mine.done == 2)
        #expect(week.minePlanned == 3)
        #expect(week.done == 4)
        #expect(
            week.spokenAfterWorkout
                == "Your plate is on. You’ve done 2 of 3 workouts this week. 4 of 10 with friends.")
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

    @Test("a group that walks keeps its trail on Monday, and one that only walks has no bar")
    func walkers() {
        let quiet = WeekTogetherRecord(from: "2026-12-14", planned: 10, plates: [], distances: [])
        #expect(FriendsWeek(tab: tab(quiet, latest: [walk()]), own: OwnWeek(), monday: monday).showsTrail)
        #expect(!FriendsWeek(tab: tab(quiet), own: OwnWeek(), monday: monday).showsTrail)
        let unplanned = WeekTogetherRecord(from: monday, planned: 0, plates: [], distances: [])
        let week = FriendsWeek(tab: tab(unplanned), own: OwnWeek(), monday: monday)
        #expect(!week.showsBar && week.showsTrail)
    }

    @Test("a lifter who hides their days is on neither picture")
    func hidden() {
        let shared = WeekTogetherRecord(
            from: monday, planned: 7, plates: [], distances: [.init(athleteID: "m", metres: 8000)])
        let week = FriendsWeek(
            tab: tab(shared), own: OwnWeek(days: ["2026-12-22"], metres: 900), monday: monday, sharesDays: false)
        #expect(week.plates.isEmpty)
        #expect(week.walkers.map(\.id) == ["m"])
    }

    @Test("a copy saved before the bar shows neither picture")
    func oldCopy() {
        let week = FriendsWeek(tab: tab(nil), own: OwnWeek(days: ["2026-12-22"]), monday: monday)
        #expect(!week.showsBar && !week.showsTrail)
    }
}
