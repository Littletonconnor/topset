import Foundation

// The Ran with routes' bodies: packages/schema/src/ranWith.ts. Ids stay
// strings. Codable both ways, so the phone keeps the last answer.

/// A friend's ask waiting on the lifter: "Ana ran with you?"
public struct RanWithAskRecord: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var fromID: String
    public var fromName: String
    /// "2026-12-16".
    public var localDate: String
    public var metres: Double
    public var seconds: Double?
    /// The lifter's own run a yes links; nil means a yes adds one.
    public var match: String?

    enum CodingKeys: String, CodingKey {
        case id, metres, seconds, match
        case fromID = "from_id"
        case fromName = "from_name"
        case localDate = "local_date"
    }
}

/// One friend on one of the lifter's runs.
public struct RanWithLinkRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case asked, together }

    public var id: String
    /// The lifter's run.
    public var sessionID: String
    public var friendID: String
    public var displayName: String
    public var state: State

    enum CodingKeys: String, CodingKey {
        case id, state
        case sessionID = "session_id"
        case friendID = "friend_id"
        case displayName = "display_name"
    }
}

/// GET /v1/friends/runs.
public struct RunsTogetherRecord: Codable, Hashable, Sendable {
    public var asks: [RanWithAskRecord]
    public var links: [RanWithLinkRecord]

    public static let empty = RunsTogetherRecord(asks: [], links: [])

    public init(asks: [RanWithAskRecord], links: [RanWithLinkRecord]) {
        self.asks = asks
        self.links = links
    }
}

/// PUT /v1/friends/runs/{id}/with's body.
public struct RanWithSpecRecord: Codable, Hashable, Sendable {
    public var friendIDs: [String]

    public init(friendIDs: [String]) {
        self.friendIDs = friendIDs
    }

    enum CodingKeys: String, CodingKey {
        case friendIDs = "friend_ids"
    }
}

/// POST /v1/friends/runs/asks/{id}/answer's body.
public struct RanWithAnswerRecord: Codable, Hashable, Sendable {
    public var yes: Bool

    public init(yes: Bool) {
        self.yes = yes
    }
}

/// GET /v1/friends/runs/{id}/nearby.
public struct RunNearbyRecord: Codable, Hashable, Sendable {
    public var friendIDs: [String]

    enum CodingKeys: String, CodingKey {
        case friendIDs = "friend_ids"
    }
}
