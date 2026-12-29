import Contracts
import Foundation

/// A friend's friends as their page lists them: people to ask first, then the friends you share, with you last.
struct TheirFriends: Equatable {
    let others: [FriendOfFriendRecord]
    let shared: [FriendOfFriendRecord]

    /// - Parameters:
    ///   - friends: the list as last read, already in order.
    ///   - people: everyone on the lifter's own Friends, which hears of a new or a removed friend first.
    init(_ friends: [FriendOfFriendRecord], people: [FriendRecord]) {
        let mine = Set(people.filter { !$0.me }.map(\.athleteID))
        shared = friends.filter { $0.standing == .me || mine.contains($0.athleteID) }
        others = friends.filter { $0.standing != .me && !mine.contains($0.athleteID) }
    }

    /// How many friends they have; nil once they keep them to themselves. A copy saved before the count has the list.
    static func howMany(_ page: FriendPageRecord) -> Int? { page.friendsCount ?? page.friends?.count }

    /// "9 friends".
    static func count(_ friends: Int) -> String {
        friends == 1 ? String(localized: "1 friend") : String(localized: "\(friends) friends")
    }

    /// Why the list is shorter than the count, and what fills it: someone shows once their own phone has told them.
    /// Nil when everyone is on it.
    static func toCome(_ page: FriendPageRecord) -> String? {
        guard let count = howMany(page) else { return nil }
        guard let friends = page.friends else {
            let name = page.friend.firstName
            // The lifter is always one of them.
            return count == 1
                ? String(localized: "You’re \(name)’s first friend here.")
                : String(localized: "You’ll see who they are once \(name) updates Topset and taps OK on Today.")
        }
        switch count - friends.count {
        case ..<1: return nil
        case 1: return String(localized: "1 more shows here once they update Topset and tap OK on Today.")
        case let more:
            return String(localized: "\(more) more show here once they update Topset and tap OK on Today.")
        }
    }

    /// "Also friends with Jo and Riley"; nil when the lifter knows them through this friend alone.
    static func also(_ person: FriendOfFriendRecord) -> String? {
        FriendsText.everyone(person.mutual.map(FriendsText.firstName)).map {
            String(localized: "Also friends with \($0)")
        }
    }
}
