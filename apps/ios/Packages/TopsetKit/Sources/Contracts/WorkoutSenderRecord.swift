/// Who sent a workout link: GET /v1/friends/senders/{code}. As little as the link's page shows.
public struct WorkoutSenderRecord: Codable, Hashable, Sendable {
    public var firstName: String
    public var standing: FriendOfFriendRecord.Standing

    enum CodingKeys: String, CodingKey {
        case standing
        case firstName = "first_name"
    }

    public init(firstName: String, standing: FriendOfFriendRecord.Standing) {
        self.firstName = firstName
        self.standing = standing
    }
}
