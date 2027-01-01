import Foundation
import Testing

@testable import Contracts
@testable import DesignSystem
@testable import Friends

@MainActor
@Suite("Who trained on which day")
struct FriendsRackTests {
    /// A Thursday.
    private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 9)) ?? .now

    private func person(_ id: String, me: Bool = false, days: [String]?) -> FriendRecord {
        FriendRecord(
            athleteID: id, displayName: id.capitalized, me: me, friendsSince: nil,
            week: days == nil ? nil : .init(trained: 1, planned: 3), days: days ?? [])
    }

    private func rack(_ people: [FriendRecord], sharesDays: Bool = true) -> (FriendsRack, FriendsWeek) {
        let tab = FriendsTabRecord(people: people, latest: [], strength: [])
        let week = FriendsWeek(tab: tab, own: OwnWeek(days: ["2026-12-24"]), monday: "2026-12-21")
        return (FriendsRack(tab, week: week, sharesDays: sharesDays, now: now), week)
    }

    @Test("the lifter's shelf is first, with what this phone has saved, then whoever trained most in seven days")
    func people() {
        let (friends, _) = rack([
            person("sam", me: true, days: ["2026-12-20"]), person("maya", days: ["2026-12-19", "2026-12-17"]),
            person("jo", days: ["2026-12-18", "2026-12-25"]), person("theo", days: nil),
        ])
        #expect(friends.rack.shelves.map(\.id) == ["sam", "jo", "maya"])
        #expect(
            friends.rack.shelves.map(\.trained) == [[2, 6], [0, 6], [1]],
            "tomorrow, for a friend further east, is under today, and December 17 is a week back")
    }

    @Test("the lifter's shelf says You, with their own initial on the face as everywhere else")
    func face() {
        let (friends, _) = rack([person("sam", me: true, days: [])])
        #expect(
            friends.rack.shelves.first?.front
                == .person(name: "You", owner: .init(id: "sam", isMe: true, fullName: "Sam")))
    }

    @Test("someone who hides their workouts, or doesn't fit, is left for the list under it")
    func without() {
        let (small, week) = rack([
            person("sam", me: true, days: []), person("maya", days: ["2026-12-01"]), person("theo", days: nil),
        ])
        #expect(small.without(week.friends).map(\.id) == ["theo"])
        let (full, all) = rack(
            [person("sam", me: true, days: [])] + (1...7).map { person("f\($0)", days: ["2026-12-0\($0)"]) })
        #expect(full.rack.shelves.count == FriendsRack.most)
        #expect(full.without(all.friends).count == 3)
    }

    @Test("under it, the largest text has a few friends in rows and then the way to all, never fifty rows")
    func under() {
        let (few, some) = rack([
            person("sam", me: true, days: []), person("maya", days: ["2026-12-01"]), person("theo", days: nil),
        ])
        #expect(FriendsRack.under(few, some.friends, isLargest: false).rows.map(\.id) == ["theo"])
        #expect(FriendsRack.under(few, some.friends, isLargest: false).hasMore == false)
        #expect(FriendsRack.under(few, some.friends, isLargest: true).rows.count == 2)
        #expect(FriendsRack.under(few, some.friends, isLargest: true).hasMore == false)
        let (full, all) = rack(
            [person("sam", me: true, days: [])] + (10...59).map { person("f\($0)", days: ["2026-12-20"]) })
        #expect(FriendsRack.under(full, all.friends, isLargest: false).rows.isEmpty)
        #expect(FriendsRack.under(full, all.friends, isLargest: false).hasMore)
        #expect(FriendsRack.under(full, all.friends, isLargest: true).rows.count == FriendsRack.most)
        #expect(FriendsRack.under(full, all.friends, isLargest: true).hasMore)
    }

    @Test("a lifter who hides their own days isn't on it")
    func hidden() {
        let (friends, _) = rack(
            [person("sam", me: true, days: []), person("maya", days: ["2026-12-20"])], sharesDays: false)
        #expect(friends.rack.shelves.map(\.id) == ["maya"])
        #expect(rack([person("sam", me: true, days: [])], sharesDays: false).0.isEmpty)
    }
}
