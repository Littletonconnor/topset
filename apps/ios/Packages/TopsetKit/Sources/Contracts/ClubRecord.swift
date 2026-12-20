import Foundation

// The running club routes' bodies: packages/schema/src/clubs.ts. Ids stay
// strings. Codable both ways, so the phone keeps the last answer and the
// club screens open with it.

/// PUT /v1/friends/clubs/{id}'s body.
public struct ClubSpecRecord: Codable, Hashable, Sendable {
    /// "clb_" and a ULID, made on the phone so a resend makes nothing new.
    public var id: String
    public var name: String
    public var friendIDs: [String]

    public init(id: String, name: String, friendIDs: [String]) {
        self.id = id
        self.name = name
        self.friendIDs = friendIDs
    }

    enum CodingKeys: String, CodingKey {
        case id, name
        case friendIDs = "friend_ids"
    }
}

/// POST /v1/friends/clubs/{id}/invite's body.
public struct ClubInviteRecord: Codable, Hashable, Sendable {
    public var friendIDs: [String]

    public init(friendIDs: [String]) {
        self.friendIDs = friendIDs
    }

    enum CodingKeys: String, CodingKey {
        case friendIDs = "friend_ids"
    }
}

/// PUT /v1/friends/clubs/{id}/goal's body.
public struct ClubGoalRecord: Codable, Hashable, Sendable {
    public var goalM: Double

    public init(goalM: Double) {
        self.goalM = goalM
    }

    enum CodingKeys: String, CodingKey {
        case goalM = "goal_m"
    }
}

/// Someone in a club, or invited to it.
public struct ClubMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, joined }

    public var athleteID: String
    /// Full name for a friend or you; first name and initial otherwise.
    public var displayName: String
    public var me: Bool
    /// A friend of the reader; the rest get Add friend.
    public var friend: Bool
    public var state: State
    /// Metres run this month while a member.
    public var metres: Double

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, friend, state, metres
        case athleteID = "athlete_id"
        case displayName = "display_name"
    }
}

/// One finished month of a club.
public struct ClubMonthRecord: Codable, Hashable, Sendable, Identifiable {
    /// "2026-12".
    public var month: String
    public var goalM: Double
    public var metres: Double
    public var reached: Bool

    public var id: String { month }

    enum CodingKeys: String, CodingKey {
        case month, metres, reached
        case goalM = "goal_m"
    }
}

/// A running club the lifter is in or was invited to.
public struct ClubRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, joined }

    public var id: String
    public var name: String
    public var state: State
    /// Who invited the lifter, while invited.
    public var invitedBy: String?
    /// The lifter sets this month's goal.
    public var canEditGoal: Bool
    /// "2026-12".
    public var month: String
    public var goalM: Double
    /// Everyone's metres this month.
    public var metres: Double
    /// You first, then by name. Never ranked.
    public var members: [ClubMemberRecord]
    /// Finished months, newest first.
    public var months: [ClubMonthRecord]

    enum CodingKeys: String, CodingKey {
        case id, name, state, month, metres, members, months
        case invitedBy = "invited_by"
        case canEditGoal = "can_edit_goal"
        case goalM = "goal_m"
    }
}

/// GET /v1/friends/clubs.
public struct ClubsRecord: Codable, Hashable, Sendable {
    /// Invites first, then the lifter's clubs by name.
    public var clubs: [ClubRecord]

    public static let empty = ClubsRecord(clubs: [])

    public init(clubs: [ClubRecord]) {
        self.clubs = clubs
    }
}
