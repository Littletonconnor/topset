import DesignSystem
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("What friends are waiting on")
struct FriendsWaitingTests {
    private func person(_ name: String, me: Bool = false) -> FriendRecord {
        FriendRecord(athleteID: "ath_\(name)", displayName: name, me: me, friendsSince: nil, week: nil)
    }

    private func tab(_ friends: [String]) -> FriendsTabRecord {
        FriendsTabRecord(people: [person("Sam", me: true)] + friends.map { person($0) }, latest: [], strength: [])
    }

    @Test("the question about weights names a lone friend, and speaks for all of them otherwise")
    func question() {
        #expect(WaitingItem.weightsQuestion(tab(["Justin Park"])) == "Show Justin your weights?")
        #expect(WaitingItem.weightsQuestion(tab(["Justin Park", "Maya"])) == "Show friends your weights?")
    }
}
