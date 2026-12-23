import Foundation

// The Friends routes' bodies: packages/schema/src/friends.ts. Ids stay
// strings: the phone only passes them back to the server. Codable both ways,
// so the phone keeps the last answer in its database and opens the tab from it.

/// A lifter's friend link: GET and POST /v1/friends/link.
public struct FriendLinkRecord: Codable, Hashable, Sendable {
    /// Ten letters and digits.
    public var code: String
    /// "https://mcp.gettopset.app/f/<code>".
    public var url: String

    public init(code: String, url: String) {
        self.code = code
        self.url = url
    }
}

/// Who a link belongs to, for "Add Sam as a friend?": GET /v1/friends/invites/{code}.
public struct FriendInviteRecord: Codable, Hashable, Sendable {
    public var athleteID: String
    public var displayName: String
    public var alreadyFriends: Bool

    enum CodingKeys: String, CodingKey {
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case alreadyFriends = "already_friends"
    }

    public init(athleteID: String, displayName: String, alreadyFriends: Bool) {
        self.athleteID = athleteID
        self.displayName = displayName
        self.alreadyFriends = alreadyFriends
    }
}

/// What every friend may see: GET and PUT /v1/friends/sharing.
public struct FriendSharingRecord: Codable, Hashable, Sendable {
    public var days: Bool
    public var workouts: Bool
    public var strength: Bool
    public var weights: Bool

    /// Weights start off; the rest start on.
    public static let defaults = FriendSharingRecord(days: true, workouts: true, strength: true, weights: false)

    public init(days: Bool, workouts: Bool, strength: Bool, weights: Bool) {
        self.days = days
        self.workouts = workouts
        self.strength = strength
        self.weights = weights
    }
}

/// Days trained this week against days planned; nil planned with no program or usual days.
public struct FriendWeekRecord: Codable, Hashable, Sendable {
    public var trained: Int
    public var planned: Int?

    public init(trained: Int, planned: Int?) {
        self.trained = trained
        self.planned = planned
    }
}

/// One person on the tab: the reader first, then friends.
public struct FriendRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String
    public var me: Bool
    public var friendsSince: Date?
    /// nil when this friend doesn't share days trained.
    public var week: FriendWeekRecord?

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, week
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case friendsSince = "friends_since"
    }
}

/// A lift in a friend's workout.
public struct FriendLiftRecord: Codable, Hashable, Sendable {
    public struct TopSet: Codable, Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int
        public var rpe: Int?

        public init(loadLb: Double, reps: Int, rpe: Int?) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
        }

        enum CodingKeys: String, CodingKey {
            case reps, rpe
            case loadLb = "load_lb"
        }
    }

    public var exerciseID: String
    /// Only when the friend shares weights.
    public var topSet: TopSet?
    /// The best est. max on this lift in the last 6 months.
    public var newBest: Bool

    public init(exerciseID: String, topSet: TopSet? = nil, newBest: Bool) {
        self.exerciseID = exerciseID
        self.topSet = topSet
        self.newBest = newBest
    }

    enum CodingKeys: String, CodingKey {
        case exerciseID = "exercise_id"
        case topSet = "top_set"
        case newBest = "new_best"
    }
}

/// Someone who cheered a workout.
public struct CheererRecord: Codable, Hashable, Sendable {
    public var athleteID: String
    public var displayName: String

    public init(athleteID: String, displayName: String) {
        self.athleteID = athleteID
        self.displayName = displayName
    }

    enum CodingKeys: String, CodingKey {
        case athleteID = "athlete_id"
        case displayName = "display_name"
    }
}

/// A friend's finished workout.
public struct FriendWorkoutRecord: Codable, Hashable, Sendable, Identifiable {
    public var sessionID: String
    public var athleteID: String
    public var displayName: String
    public var name: String
    /// "2026-12-18".
    public var localDate: String
    public var minutes: Int?
    /// How far a run or a walk went; nil for a workout with a lift in it, and
    /// in a copy saved before the trail.
    public var metres: Double?
    public var lifts: [FriendLiftRecord]
    public var cheeredBy: [CheererRecord]
    /// The reader cheered it.
    public var cheered: Bool

    public var id: String { "\(athleteID):\(sessionID)" }

    enum CodingKeys: String, CodingKey {
        case name, minutes, metres, lifts, cheered
        case sessionID = "session_id"
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case localDate = "local_date"
        case cheeredBy = "cheered_by"
    }
}

/// One row of a strength board.
public struct StrengthRowRecord: Codable, Hashable, Sendable {
    public var athleteID: String
    public var displayName: String
    public var me: Bool
    /// "beginner" to "elite"; nil reads "No level yet".
    public var level: String?
    /// Percent the est. max rose in 12 weeks.
    public var gainPct: Double?

    enum CodingKeys: String, CodingKey {
        case me, level
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case gainPct = "gain_pct"
    }
}

/// Everyone who logs one lift.
public struct StrengthBoardRecord: Codable, Hashable, Sendable, Identifiable {
    public var exerciseID: String
    public var rows: [StrengthRowRecord]

    public var id: String { exerciseID }

    enum CodingKeys: String, CodingKey {
        case rows
        case exerciseID = "exercise_id"
    }
}

/// GET /v1/friends.
public struct FriendsTabRecord: Codable, Hashable, Sendable {
    /// The reader first; empty with no friends.
    public var people: [FriendRecord]
    /// Friends' workouts, newest first.
    public var latest: [FriendWorkoutRecord]
    /// The reader's own newest workouts, with who cheered them; nil in a copy
    /// saved before the server sent them.
    public var mine: [FriendWorkoutRecord]?
    /// The bar and the trail everyone shares; nil in a copy saved before them.
    public var week: WeekTogetherRecord?
    public var strength: [StrengthBoardRecord]

    public static let empty = FriendsTabRecord(people: [], latest: [], strength: [])

    public init(
        people: [FriendRecord], latest: [FriendWorkoutRecord], mine: [FriendWorkoutRecord]? = nil,
        week: WeekTogetherRecord? = nil, strength: [StrengthBoardRecord]
    ) {
        self.people = people
        self.latest = latest
        self.mine = mine
        self.week = week
        self.strength = strength
    }
}

/// Both levels on a lift two friends share.
public struct SharedLiftRecord: Codable, Hashable, Sendable {
    public var exerciseID: String
    public var mine: String?
    public var theirs: String?

    enum CodingKeys: String, CodingKey {
        case mine, theirs
        case exerciseID = "exercise_id"
    }
}

/// GET /v1/friends/{id}.
public struct FriendPageRecord: Codable, Hashable, Sendable {
    public var friend: FriendRecord
    public var lastMonthDays: Int?
    public var lifts: [SharedLiftRecord]
    public var workouts: [FriendWorkoutRecord]
    /// Weeks and duels between the reader and this friend; nil in a copy saved before challenges.
    public var record: HeadToHeadRecord?
    /// This friend's trophy case.
    public var trophies: [TrophyCountRecord]?
    /// Runs together this month and the reader's distance on them; nil before any.
    public var runsTogether: RunsTogetherCount?

    enum CodingKeys: String, CodingKey {
        case friend, lifts, workouts, record, trophies
        case lastMonthDays = "last_month_days"
        case runsTogether = "runs_together"
    }
}

/// Runs two friends ran together in a month.
public struct RunsTogetherCount: Codable, Hashable, Sendable {
    public var runs: Int
    public var metres: Double
}

/// PUT /v1/friends/{id}/report's body.
public struct FriendReportRecord: Codable, Hashable, Sendable {
    public enum Reason: String, Codable, Sendable, CaseIterable {
        case name, photo, pretending, spam, other
    }

    /// "frp_" and a ULID, made on the phone so a resend stores nothing new.
    public var id: String
    public var reason: Reason

    public init(id: String, reason: Reason) {
        self.id = id
        self.reason = reason
    }
}
