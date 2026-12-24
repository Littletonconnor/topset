import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The foot of Friends")
struct FriendsLinksTests {
    @Test("a row shows only once it has something behind it")
    func links() {
        #expect(FriendsLinks.links(tab: .empty, challenges: .empty, month: nil).isEmpty)
        let trophies = ChallengesRecord(
            invites: [], running: [], past: [], trophies: [TrophyCountRecord(kind: .planKept, count: 1)])
        let links = FriendsLinks.links(tab: .empty, challenges: trophies, month: "2026-11")
        #expect(links.map(\.id) == ["past", "recap"])
    }
}
