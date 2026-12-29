import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A rack of workouts")
struct WorkoutRackTests {
    private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 9)) ?? .now

    private func person(_ id: String, me: Bool = false, days: [String]?, bests: [String] = []) -> FriendRecord {
        FriendRecord(
            athleteID: id, displayName: id.capitalized, me: me, friendsSince: nil,
            week: days == nil ? nil : .init(trained: 1, planned: 3), days: days ?? [], bestDays: bests)
    }

    private func rack(_ people: [FriendRecord], sharesDays: Bool = true) -> (WorkoutRack, FriendsWeek) {
        let tab = FriendsTabRecord(people: people, latest: [], strength: [])
        let week = FriendsWeek(tab: tab, own: OwnWeek(days: ["2026-12-24"]), monday: "2026-12-21")
        return (WorkoutRack(tab, week: week, sharesDays: sharesDays, now: now), week)
    }

    @Test("a friend's months are a shelf each, this one last, with a kettlebell a day and gold for a new best")
    func months() {
        let rack = WorkoutRack(
            days: ["2026-12-22", "2026-10-02", "2026-12-20", "2026-12-20", "2026-09-29"], bests: ["2026-12-22"],
            color: .green, now: now)
        #expect(rack.shelves.map(\.id) == ["2026-10", "2026-11", "2026-12"])
        #expect(
            rack.shelves.last
                == KettlebellShelf(id: "2026-12", name: "December", bells: [false, true], color: .green))
        #expect(rack.total == 3, "a day before those months isn't counted")
    }

    @Test("the lifter's shelf is first, with what this phone has saved, then whoever trained most in four weeks")
    func people() {
        let (rack, _) = rack([
            person("sam", me: true, days: ["2026-12-20"]), person("maya", days: ["2026-12-01"]),
            person("jo", days: ["2026-12-02", "2026-12-24", "2026-11-26"]), person("theo", days: nil),
        ])
        #expect(rack.shelves.map(\.id) == ["sam", "jo", "maya"])
        #expect(rack.total == 5, "November 26 is more than 28 days back")
    }

    @Test("someone who hides their workouts, or doesn't fit, is left for the list under it")
    func without() {
        let (small, week) = rack([
            person("sam", me: true, days: []), person("maya", days: ["2026-12-01"]), person("theo", days: nil),
        ])
        #expect(small.without(week.friends).map(\.id) == ["theo"])
        let many = (1...7).map { person("f\($0)", days: ["2026-12-0\($0)"]) }
        let (full, all) = rack([person("sam", me: true, days: [])] + many)
        #expect(full.shelves.count == WorkoutRack.most)
        #expect(full.without(all.friends).count == 3)
    }

    @Test("a lifter who hides their own days isn't on it")
    func hidden() {
        let (rack, _) = rack(
            [person("sam", me: true, days: []), person("maya", days: ["2026-12-01"])], sharesDays: false)
        #expect(rack.shelves.map(\.id) == ["maya"])
    }
}
