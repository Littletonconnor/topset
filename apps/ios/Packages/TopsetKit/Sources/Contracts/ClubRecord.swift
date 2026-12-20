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

/// PUT /v1/friends/clubs/{id}/name's body.
public struct ClubRenameRecord: Codable, Hashable, Sendable {
    public var name: String

    public init(name: String) {
        self.name = name
    }
}

/// A day a member ran this month: distance and moving time. Never heart rate, splits or route.
public struct ClubRunDayRecord: Codable, Hashable, Sendable, Identifiable {
    /// "2026-12-14".
    public var localDate: String
    public var metres: Double
    public var seconds: Double?

    public var id: String { localDate }

    enum CodingKeys: String, CodingKey {
        case metres, seconds
        case localDate = "local_date"
    }
}

/// Easy, Challenging and Stretch goals from what everyone in the club usually runs.
public struct ClubGoalChoicesRecord: Codable, Hashable, Sendable {
    /// Everyone's usual month added up; 0 when nobody has run.
    public var usualM: Double
    public var easyM: Double
    public var challengingM: Double
    public var stretchM: Double

    public init(usualM: Double, easyM: Double, challengingM: Double, stretchM: Double) {
        self.usualM = usualM
        self.easyM = easyM
        self.challengingM = challengingM
        self.stretchM = stretchM
    }

    enum CodingKeys: String, CodingKey {
        case usualM = "usual_m"
        case easyM = "easy_m"
        case challengingM = "challenging_m"
        case stretchM = "stretch_m"
    }
}

/// Someone in a club, or invited to it.
public struct ClubMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, joined, declined }

    public var athleteID: String
    /// Full name for a friend or you; first name and initial otherwise.
    public var displayName: String
    public var me: Bool
    /// A friend of the reader; the rest get Add friend.
    public var friend: Bool
    public var state: State
    /// Who sent the invite and their local day, while invited or declined.
    public var invitedBy: String?
    public var invitedOn: String?
    /// Said Not now once: the club may ask one more time.
    public var canInviteAgain = false
    /// Metres run this month while a member.
    public var metres: Double
    /// Days with a run this month, oldest first. Optional for answers kept from before.
    public var runs: [ClubRunDayRecord]?
    /// What they usually run in a month, for members in the club.
    public var usualM: Double?

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, friend, state, metres, runs
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case invitedBy = "invited_by"
        case invitedOn = "invited_on"
        case canInviteAgain = "can_invite_again"
        case usualM = "usual_m"
    }
}

/// One finished month of a club.
public struct ClubMonthRecord: Codable, Hashable, Sendable, Identifiable {
    /// "2026-12".
    public var month: String
    public var goalM: Double
    public var metres: Double
    /// What the lifter ran toward it.
    public var mineM: Double?
    public var reached: Bool

    public var id: String { month }

    enum CodingKeys: String, CodingKey {
        case month, metres, reached
        case goalM = "goal_m"
        case mineM = "mine_m"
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
    /// Who made the club.
    public var maker: String?
    /// The lifter may rename it: its maker, or the earliest member once the maker left.
    public var canRename = false
    /// The lifter made it and is still in it.
    public var canDelete = false
    /// Two quiet months: the club closes at the end of this day unless someone runs.
    public var closesOn: String?
    /// While invited: the last day to answer.
    public var inviteEndsOn: String?
    /// The lifter sets this month's goal.
    public var canEditGoal: Bool
    /// "2026-12".
    public var month: String
    public var goalM: Double
    public var goalChoices: ClubGoalChoicesRecord?
    /// Everyone's metres this month.
    public var metres: Double
    /// You first, then by name. Never ranked.
    public var members: [ClubMemberRecord]
    /// Finished months, newest first.
    public var months: [ClubMonthRecord]

    enum CodingKeys: String, CodingKey {
        case id, name, state, month, metres, members, months, maker
        case invitedBy = "invited_by"
        case canRename = "can_rename"
        case canDelete = "can_delete"
        case closesOn = "closes_on"
        case inviteEndsOn = "invite_ends_on"
        case canEditGoal = "can_edit_goal"
        case goalM = "goal_m"
        case goalChoices = "goal_choices"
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

// Answers kept on the phone from before clubs had states lack the newer
// fields, so they decode with their defaults instead of failing.
extension ClubMemberRecord {
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        athleteID = try values.decode(String.self, forKey: .athleteID)
        displayName = try values.decode(String.self, forKey: .displayName)
        me = try values.decode(Bool.self, forKey: .me)
        friend = try values.decode(Bool.self, forKey: .friend)
        state = try values.decode(State.self, forKey: .state)
        invitedBy = try values.decodeIfPresent(String.self, forKey: .invitedBy)
        invitedOn = try values.decodeIfPresent(String.self, forKey: .invitedOn)
        canInviteAgain = try values.decodeIfPresent(Bool.self, forKey: .canInviteAgain) ?? false
        metres = try values.decode(Double.self, forKey: .metres)
        runs = try values.decodeIfPresent([ClubRunDayRecord].self, forKey: .runs)
        usualM = try values.decodeIfPresent(Double.self, forKey: .usualM)
    }
}

extension ClubRecord {
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        state = try values.decode(State.self, forKey: .state)
        invitedBy = try values.decodeIfPresent(String.self, forKey: .invitedBy)
        maker = try values.decodeIfPresent(String.self, forKey: .maker)
        canRename = try values.decodeIfPresent(Bool.self, forKey: .canRename) ?? false
        canDelete = try values.decodeIfPresent(Bool.self, forKey: .canDelete) ?? false
        closesOn = try values.decodeIfPresent(String.self, forKey: .closesOn)
        inviteEndsOn = try values.decodeIfPresent(String.self, forKey: .inviteEndsOn)
        canEditGoal = try values.decode(Bool.self, forKey: .canEditGoal)
        month = try values.decode(String.self, forKey: .month)
        goalM = try values.decode(Double.self, forKey: .goalM)
        goalChoices = try values.decodeIfPresent(ClubGoalChoicesRecord.self, forKey: .goalChoices)
        metres = try values.decode(Double.self, forKey: .metres)
        members = try values.decode([ClubMemberRecord].self, forKey: .members)
        months = try values.decode([ClubMonthRecord].self, forKey: .months)
    }
}
