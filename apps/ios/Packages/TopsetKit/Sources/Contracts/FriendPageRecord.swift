import Foundation

// A friend's page: packages/schema/src/friends.ts.

/// Both levels on a lift two friends share.
public struct SharedLiftRecord: Codable, Hashable, Sendable {
    public var exerciseID: String
    public var mine: String?
    public var theirs: String?
    /// Percent each one's est. max rose in 12 weeks; nil with no set 12 weeks ago, and in a copy saved before gains.
    public var myGainPct: Double?
    public var theirGainPct: Double?

    enum CodingKeys: String, CodingKey {
        case mine, theirs
        case myGainPct = "my_gain_pct"
        case theirGainPct = "their_gain_pct"
        case exerciseID = "exercise_id"
    }
}

extension SharedLiftRecord {
    /// A copy saved before gains has neither.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            exerciseID: try values.decode(String.self, forKey: .exerciseID),
            mine: try values.decodeIfPresent(String.self, forKey: .mine),
            theirs: try values.decodeIfPresent(String.self, forKey: .theirs),
            myGainPct: try values.decodeIfPresent(Double.self, forKey: .myGainPct),
            theirGainPct: try values.decodeIfPresent(Double.self, forKey: .theirGainPct))
    }
}

/// One of a friend's lifts, as a row of the list on their page.
public struct TrainedLiftRecord: Codable, Hashable, Sendable {
    public var exerciseID: String
    /// "2026-12-18", only when the friend shares days.
    public var lastDate: String?
    /// Only when the friend shares weights; nil too for a lift done with none, and in a copy saved before it.
    public var weight: Weight?
    /// Percent the est. max rose in 12 weeks; nil with no set 12 weeks ago.
    public var gainPct: Double?

    enum CodingKeys: String, CodingKey {
        case weight
        case exerciseID = "exercise_id"
        case lastDate = "last_date"
        case gainPct = "gain_pct"
    }
}

extension TrainedLiftRecord {
    /// The weight the lift's page leads with, and where it was before.
    public struct Weight: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// Nil with one workout, none lately, or while the friend keeps their days private.
        public var was: Start?

        enum CodingKeys: String, CodingKey {
            case was
            case loadLb = "load_lb"
        }
    }

    /// The weight a gain counts from.
    public struct Start: Codable, Hashable, Sendable {
        public var loadLb: Double
        /// "2026-10-01" for all of October, or the lift's first day.
        public var since: String
        public var wholeMonth: Bool

        enum CodingKeys: String, CodingKey {
            case since
            case loadLb = "load_lb"
            case wholeMonth = "whole_month"
        }
    }
}

/// GET /v1/friends/{id}.
public struct FriendPageRecord: Codable, Hashable, Sendable {
    public var friend: FriendRecord
    public var lastMonthDays: Int?
    public var lifts: [SharedLiftRecord]
    /// Every lift the friend shows, the last trained first; nil in a copy saved before the list.
    public var trained: [TrainedLiftRecord]?
    public var workouts: [FriendWorkoutRecord]
    /// Weeks and duels between the reader and this friend; nil in a copy saved before challenges.
    public var record: HeadToHeadRecord?
    /// This friend's trophy case.
    public var trophies: [TrophyCountRecord]?
    /// Runs together this month and the reader's distance on them; nil before any.
    public var runsTogether: RunsTogetherCount?
    /// This friend's friends, the reader last; nil while they keep them to themselves, and in a copy saved before it.
    public var friends: [FriendOfFriendRecord]?
    /// How many friends they have, the reader and people not told about friends of friends yet included; nil once this
    /// friend keeps them to themselves, and in a copy saved before it.
    public var friendsCount: Int?

    enum CodingKeys: String, CodingKey {
        case friend, lifts, trained, workouts, record, trophies, friends
        case lastMonthDays = "last_month_days"
        case runsTogether = "runs_together"
        case friendsCount = "friends_count"
    }
}

/// Runs two friends ran together in a month.
public struct RunsTogetherCount: Codable, Hashable, Sendable {
    public var runs: Int
    public var metres: Double
}

extension FriendPageRecord {
    /// Leaves out trophies newer than this build.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            friend: try values.decode(FriendRecord.self, forKey: .friend),
            lastMonthDays: try values.decodeIfPresent(Int.self, forKey: .lastMonthDays),
            lifts: try values.decode([SharedLiftRecord].self, forKey: .lifts),
            trained: try values.decodeIfPresent([TrainedLiftRecord].self, forKey: .trained),
            workouts: try values.decode([FriendWorkoutRecord].self, forKey: .workouts),
            record: try values.decodeIfPresent(HeadToHeadRecord.self, forKey: .record),
            trophies: try values.decodeIfPresent(KnownList<TrophyCountRecord>.self, forKey: .trophies)?.elements,
            runsTogether: try values.decodeIfPresent(RunsTogetherCount.self, forKey: .runsTogether),
            friends: try values.decodeIfPresent([FriendOfFriendRecord].self, forKey: .friends),
            friendsCount: try values.decodeIfPresent(Int.self, forKey: .friendsCount))
    }
}
