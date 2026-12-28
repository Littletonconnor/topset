import Foundation

// Finding friends through friends: packages/schema/src/friends.ts.

/// Someone in a friend's list of friends: a name and a photo, never their training.
public struct FriendOfFriendRecord: Codable, Hashable, Sendable, Identifiable {
    public enum Standing: String, Codable, Sendable {
        case me, friend, stranger
        /// The reader asked to add them.
        case asked
    }

    public var athleteID: String
    public var displayName: String
    public var standing: Standing
    /// The version of the photo they show; nil when they show none.
    public var photo: String?
    /// The reader's other friends who know them too, A to Z.
    public var mutual: [String]

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case standing, photo, mutual
        case athleteID = "athlete_id"
        case displayName = "display_name"
    }

    public init(
        athleteID: String, displayName: String, standing: Standing, photo: String? = nil, mutual: [String] = []
    ) {
        self.athleteID = athleteID
        self.displayName = displayName
        self.standing = standing
        self.photo = photo
        self.mutual = mutual
    }
}

/// Someone who asked to be the reader's friend, waiting for an answer.
public struct FriendAskRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String
    public var askedAt: Date
    /// The friends they share, A to Z.
    public var mutual: [String]

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case mutual
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case askedAt = "asked_at"
    }

    public init(athleteID: String, displayName: String, askedAt: Date, mutual: [String] = []) {
        self.athleteID = athleteID
        self.displayName = displayName
        self.askedAt = askedAt
        self.mutual = mutual
    }
}
