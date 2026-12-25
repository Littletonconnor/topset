import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Where you are on the trail")
struct TrailStandingTests {
    private let names = ["me": "Sam", "m": "Maya Okafor", "j": "Jo Park"]

    private func week(_ metres: [String: Double]) -> FriendsWeek {
        let people = names.keys.sorted().map { id in
            FriendRecord(athleteID: id, displayName: names[id] ?? "", me: id == "me", friendsSince: nil, week: nil)
        }
        let distances = metres.sorted { $0.value > $1.value }.map {
            WeekTogetherRecord.Distance(athleteID: $0.key, metres: $0.value)
        }
        let shared = WeekTogetherRecord(from: "2026-12-21", planned: 0, plates: [], distances: distances)
        return FriendsWeek(
            tab: FriendsTabRecord(people: people, latest: [], week: shared, strength: []), own: OwnWeek(),
            monday: "2026-12-21")
    }

    @Test("the two gaps that matter: next ahead and next behind")
    func gaps() {
        let standing = TrailStanding(week(["me": 10_000, "m": 14_000, "j": 8000]), me: "me", names: names)
        #expect(standing.place == "2nd of 3")
        #expect(
            standing.gaps == "\(FriendsText.distance(4000)) behind Maya, \(FriendsText.distance(2000)) ahead of Jo")
        #expect(standing.behind == ["j"])
        #expect(standing.passed == nil)
    }

    @Test("first out has the trail alone, and before going out you see how far a friend is")
    func alone() {
        #expect(TrailStanding(week(["me": 2000]), me: "me", names: names).place == "First out this week")
        let waiting = TrailStanding(week(["j": 3000]), me: "me", names: names)
        #expect(waiting.place == nil)
        #expect(waiting.gaps == "Jo is \(FriendsText.distance(3000)) up the trail.")
    }

    @Test("the small trail says whose miles they are, and nothing for a lifter who isn't on it")
    func own() {
        let miles = FriendsText.distance(10_000)
        #expect(TrailStanding.own(week(["me": 10_000, "m": 14_000, "j": 8000]), me: "me") == "You: \(miles), 2nd of 3")
        #expect(TrailStanding.own(week(["me": 10_000]), me: "me") == "You: \(miles), first out this week")
        #expect(TrailStanding.own(week(["j": 3000]), me: nil) == nil)
    }

    @Test("someone who was behind last time and is ahead now has passed you")
    func pass() {
        let now = week(["me": 10_000, "m": 14_000, "j": 13_000])
        #expect(
            TrailStanding(now, me: "me", names: names, seen: ["j"]).passed
                == .init(id: "j", name: "Jo", ahead: FriendsText.distance(3000)))
        #expect(TrailStanding(now, me: "me", names: names).passed == nil)
        let level = week(["me": 10_000, "j": 10_000])
        #expect(TrailStanding(level, me: "me", names: names, seen: ["j"]).passed == nil, "level is not a pass")
    }
}
