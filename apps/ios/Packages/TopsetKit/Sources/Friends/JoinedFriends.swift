import Contracts
import Foundation
import Store

/// The friends who just joined from the lifter's own link, or said yes when the lifter asked, and haven't been said
/// yet: "Sam joined", "You and Sam are friends".
struct JoinedFriends: Equatable {
    /// Whoever joined first is first.
    let friends: [FriendRecord]
    /// Everyone who joined this week, said or not.
    private let recent: [String]

    /// After a week it is no news, tapped or not.
    static let freshDays = 7

    /// Nil when there is nobody to say.
    /// - Parameter seen: `seenNow` as it was last saved.
    init?(_ tab: FriendsTabRecord, seen: String, today: String) {
        guard let day = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -Self.freshDays, to: day)
        else { return nil }
        let recent = tab.people
            .filter { !$0.me && ($0.joinedYou || $0.saidYes) && ($0.friendsSince ?? .distantPast) >= cutoff }
            .sorted {
                ($0.friendsSince ?? .distantPast, $0.athleteID) < ($1.friendsSince ?? .distantPast, $1.athleteID)
            }
        let said = Set(seen.split(separator: " ").map(String.init))
        friends = recent.filter { !said.contains($0.athleteID) }
        self.recent = recent.map(\.athleteID)
        if friends.isEmpty { return nil }
    }

    /// What to save once these are said. Older friends drop off it, so it stays short.
    var seenNow: String { recent.joined(separator: " ") }

    /// "Sam joined", "Sam and Riley joined"; someone with no name yet is a friend.
    var title: String {
        guard !friends.contains(where: \.isUnnamed), let names = FriendsText.everyone(friends.map(\.firstName)) else {
            if friends.contains(where: \.saidYes) {
                return friends.count == 1
                    ? String(localized: "You have a new friend") : String(localized: "\(friends.count) new friends")
            }
            return friends.count == 1
                ? String(localized: "A friend joined") : String(localized: "\(friends.count) friends joined")
        }
        guard friends.contains(where: \.saidYes) else { return String(localized: "\(names) joined") }
        return friends.count == 1
            ? String(localized: "You and \(names) are friends") : String(localized: "You’re friends with \(names)")
    }

    /// Only what is so: a side that hides its days shows no workouts.
    /// - Parameter sharesDays: whether friends see the lifter's own days.
    func detail(sharesDays: Bool) -> String {
        if sharesDays && friends.allSatisfy({ $0.week != nil }) {
            return String(localized: "You can see each other’s workouts now")
        }
        return friends.contains(where: \.saidYes)
            ? String(localized: "They said yes") : String(localized: "They opened your link")
    }

    /// "Challenge Sam", "Challenge them".
    var button: String {
        guard let friend = friends.first, friends.count == 1, !friend.isUnnamed else {
            return String(localized: "Challenge them")
        }
        return String(localized: "Challenge \(friend.firstName)")
    }

    var start: RaceStart {
        let ids = friends.prefix(Race.mostFriends).map(\.athleteID)
        return RaceStart(friendID: ids.first, others: Array(ids.dropFirst()))
    }
}
