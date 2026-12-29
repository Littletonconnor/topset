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
        #expect(TheirFriends.count(all.count) == "4 friends")
        #expect(TheirFriends.count(1) == "1 friend")
    }

    @Test("the count shows before a friend was told, and the page says what brings the names")
    func toCome() {
        func page(_ friends: [FriendOfFriendRecord]?, count: Int?) -> FriendPageRecord {
            FriendPageRecord(
                friend: friend("zia"), lifts: [], workouts: [], friends: friends, friendsCount: count)
        }
        let two = [person("jo", .friend), person("sam", .me)]
        let untold = page(nil, count: 3)
        #expect(TheirFriends.howMany(untold) == 3)
        #expect(
            TheirFriends.toCome(untold)
                == "You’ll see who they are once Zia updates Topset and taps OK on Today.")
        #expect(TheirFriends.toCome(page(nil, count: 1)) == "You’re Zia’s first friend here.")
        #expect(
            TheirFriends.toCome(page(two, count: 3))
                == "1 more shows here once they update Topset and tap OK on Today.")
        #expect(
            TheirFriends.toCome(page(two, count: 5))
                == "3 more show here once they update Topset and tap OK on Today.")
        #expect(TheirFriends.toCome(page(two, count: 2)) == nil)
        // Turned off, and a copy saved before the count.
        #expect(TheirFriends.howMany(page(nil, count: nil)) == nil && TheirFriends.toCome(page(nil, count: nil)) == nil)
        #expect(TheirFriends.howMany(page(two, count: nil)) == 2 && TheirFriends.toCome(page(two, count: nil)) == nil)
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
