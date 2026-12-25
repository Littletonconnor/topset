import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The foot of Friends")
struct FriendsLinksTests {
    @Test("a row shows only once it has something behind it")
    func links() {
        #expect(FriendsLinks.links(challenges: .empty).isEmpty)
        let trophies = ChallengesRecord(
            invites: [], running: [], past: [], trophies: [TrophyCountRecord(kind: .planKept, count: 1)])
        let links = FriendsLinks.links(challenges: trophies)
        #expect(links.map(\.id) == ["past"])
    }
}
