import Foundation

extension FriendSharingRecord {
    /// Whether people who aren't friends yet can find the lifter, in one of the places they could.
    public enum Found: Hashable, Sendable {
        /// The lifter hasn't been told on any phone that they can, so nobody finds them. Sent as nothing at all.
        case untold
        case on, off
    }

    enum CodingKeys: String, CodingKey {
        case days, workouts, strength, weights, listed
        case friendsOfFriends = "friends_of_friends"
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            days: try values.decode(Bool.self, forKey: .days),
            workouts: try values.decode(Bool.self, forKey: .workouts),
            strength: try values.decode(Bool.self, forKey: .strength),
            weights: try values.decode(Bool.self, forKey: .weights),
            friendsOfFriends: try Self.found(.friendsOfFriends, in: values),
            listed: try Self.found(.listed, in: values))
    }

    private static func found(_ key: CodingKeys, in values: KeyedDecodingContainer<CodingKeys>) throws -> Found {
        guard let on = try values.decodeIfPresent(Bool.self, forKey: key) else { return .untold }
        return on ? .on : .off
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(days, forKey: .days)
        try values.encode(workouts, forKey: .workouts)
        try values.encode(strength, forKey: .strength)
        try values.encode(weights, forKey: .weights)
        if friendsOfFriends != .untold { try values.encode(friendsOfFriends == .on, forKey: .friendsOfFriends) }
        if listed != .untold { try values.encode(listed == .on, forKey: .listed) }
    }
}
