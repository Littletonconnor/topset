import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The full bar")
struct FullBarTests {
    private let monday = "2026-12-21"

    private func full(mine: Int, friends: Int) -> FullBar? {
        let tab = FriendsTabRecord(
            people: [
                FriendRecord(
                    athleteID: "me", displayName: "Sam", me: true,
                    week: FriendWeekRecord(trained: 1, planned: mine)),
                FriendRecord(
                    athleteID: "j", displayName: "Jo Park", me: false,
                    week: FriendWeekRecord(trained: 1, planned: friends)),
            ], latest: [],
            week: .init(
                from: monday, planned: mine + friends,
                plates: [
                    .init(athleteID: "me", localDate: "2026-12-21", newBest: true),
                    .init(athleteID: "j", localDate: "2026-12-22"),
                ], distances: [.init(athleteID: "me", metres: 8000)]), strength: [])
        return FullBar(FriendsWeek(tab: tab, own: OwnWeek(), monday: monday), monday: monday)
    }

    @Test("is the lifter's own, whatever friends have left, with who else filled theirs")
    func own() throws {
        let alone = try #require(full(mine: 1, friends: 3))
        #expect(alone.bar.count == "1 of 1")
        #expect(alone.bar.bests == 1)
        #expect(alone.metres == 8000)
        #expect(alone.others.isEmpty)
        #expect(alone.id == monday)
        #expect(full(mine: 1, friends: 1)?.others.map(\.name) == ["Jo"])
    }

    @Test("friends who filled theirs are named, up to three")
    func names() {
        #expect(FriendsText.everyone([]) == nil)
        #expect(FriendsText.everyone(["Jo"]) == "Jo")
        #expect(FriendsText.everyone(["Jo", "Riley", "Maya"]) == "Jo, Riley and Maya")
        #expect(FriendsText.everyone(["Jo", "Riley", "Maya", "Theo"]) == "Jo, Riley and 2 others")
    }

    @Test("waits for every workout the lifter planned")
    func short() {
        #expect(full(mine: 2, friends: 1) == nil)
    }
}
