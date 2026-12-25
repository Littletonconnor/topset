import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Gaps after a run")
struct TrailGapTests {
    @Test("the gap ahead closes, and someone the run went past says so")
    func gaps() {
        let people = ["me", "m", "j"].map {
            FriendRecord(athleteID: $0, displayName: $0, me: $0 == "me", friendsSince: nil, week: nil)
        }
        let shared = WeekTogetherRecord(
            from: "2026-12-21", planned: 0, plates: [],
            distances: [
                .init(athleteID: "m", metres: 14_000), .init(athleteID: "me", metres: 13_000),
                .init(athleteID: "j", metres: 11_000),
            ])
        let week = FriendsWeek(
            tab: FriendsTabRecord(people: people, latest: [], week: shared, strength: []), own: OwnWeek(),
            monday: "2026-12-21")
        let gaps = TrailGap.around("me", in: week, before: 3000)
        #expect(gaps.map(\.id) == ["m", "j"])
        #expect(gaps[0].line("Maya") == "\(FriendsText.distance(1000)) behind Maya")
        #expect(gaps[0].wasLine == "It was \(FriendsText.distance(4000)) before this")
        #expect(gaps[1].wasLine == "You just went past")
        #expect(TrailGap(id: "j", now: 0, before: 1000).line("Jo") == "Level with Jo")
        #expect(TrailGap(id: "j", now: -2000, before: -500).wasLine == nil)
    }
}
