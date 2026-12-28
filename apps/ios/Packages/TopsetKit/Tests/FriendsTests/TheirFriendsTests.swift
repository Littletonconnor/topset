import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("A friend's friends")
struct TheirFriendsTests {
    private func person(
        _ id: String, _ standing: FriendOfFriendRecord.Standing, mutual: [String] = []
    ) -> FriendOfFriendRecord {
        FriendOfFriendRecord(athleteID: id, displayName: id.capitalized, standing: standing, mutual: mutual)
    }

    private func friend(_ id: String, me: Bool = false) -> FriendRecord {
        FriendRecord(athleteID: id, displayName: id.capitalized, me: me, friendsSince: nil, week: nil)
    }

    @Test("people to ask come first, then the friends you share, and the count is everyone")
    func splits() {
        let all = [person("dana", .stranger), person("luis", .asked), person("jo", .friend), person("sam", .me)]
        let list = TheirFriends(all, people: [friend("sam", me: true), friend("jo")])
        #expect(list.others.map(\.id) == ["dana", "luis"])
        #expect(list.shared.map(\.id) == ["jo", "sam"])
        #expect(TheirFriends.count(all) == "4 friends")
        #expect(TheirFriends.count([person("sam", .me)]) == "1 friend")
    }

    @Test("a friend made or removed since the list was read is in the right part of it")
    func fresher() {
        let all = [person("dana", .asked), person("jo", .friend), person("sam", .me)]
        let list = TheirFriends(all, people: [friend("sam", me: true), friend("dana")])
        #expect(list.others.map(\.id) == ["jo"])
        #expect(list.shared.map(\.id) == ["dana", "sam"])
    }

    @Test("a row names the other friends you share, by first name, and says nothing with none")
    func also() {
        #expect(TheirFriends.also(person("dana", .stranger, mutual: ["Jo Park"])) == "Also friends with Jo")
        #expect(
            TheirFriends.also(person("dana", .stranger, mutual: ["Jo Park", "Riley Chen"]))
                == "Also friends with Jo and Riley")
        #expect(TheirFriends.also(person("dana", .stranger)) == nil)
    }
}
