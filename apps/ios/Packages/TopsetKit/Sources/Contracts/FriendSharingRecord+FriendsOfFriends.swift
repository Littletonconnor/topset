import Foundation

extension FriendSharingRecord {
    /// Whether friends of friends can find the lifter by name and photo and ask to add them.
    public enum FriendsOfFriends: Hashable, Sendable {
        /// The lifter hasn't been told on any phone that they can, so nobody finds them. Sent as nothing at all.
        case untold
        case on, off
    }

    enum CodingKeys: String, CodingKey {
        case days, workouts, strength, weights
        case friendsOfFriends = "friends_of_friends"
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let found = try values.decodeIfPresent(Bool.self, forKey: .friendsOfFriends).map {
            $0 ? FriendsOfFriends.on : .off
        }
        self.init(
            days: try values.decode(Bool.self, forKey: .days),
            workouts: try values.decode(Bool.self, forKey: .workouts),
            strength: try values.decode(Bool.self, forKey: .strength),
            weights: try values.decode(Bool.self, forKey: .weights), friendsOfFriends: found ?? .untold)
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(days, forKey: .days)
        try values.encode(workouts, forKey: .workouts)
        try values.encode(strength, forKey: .strength)
        try values.encode(weights, forKey: .weights)
        if friendsOfFriends != .untold { try values.encode(friendsOfFriends == .on, forKey: .friendsOfFriends) }
    }
}
