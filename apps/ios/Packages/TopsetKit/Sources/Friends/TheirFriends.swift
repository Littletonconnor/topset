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

    /// "9 friends", everyone the list shows.
    static func count(_ friends: [FriendOfFriendRecord]) -> String {
        friends.count == 1 ? String(localized: "1 friend") : String(localized: "\(friends.count) friends")
    }

    /// "Also friends with Jo and Riley"; nil when the lifter knows them through this friend alone.
    static func also(_ person: FriendOfFriendRecord) -> String? {
        FriendsText.everyone(person.mutual.map(FriendsText.firstName)).map {
            String(localized: "Also friends with \($0)")
        }
    }
}
