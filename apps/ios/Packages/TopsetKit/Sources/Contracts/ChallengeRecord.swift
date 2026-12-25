import Foundation

// The challenge routes' bodies: packages/schema/src/challenges.ts and
// challengeParts.ts. Ids stay strings. Codable both ways, so the phone keeps
// the last answer and the Friends tab opens with it.

/// A week, a lift duel, a weekly league, a goal together, a miles duel, a miles goal, a miles race,
/// Week together, a week two people play on the same side, or a week of cardio minutes.
public enum ChallengeKind: String, Codable, Hashable, Sendable, CaseIterable {
    case week, duel, league, goal, miles
    case milesGoal = "miles_goal"
    case milesRace = "miles_race"
    case both, minutes

    /// Week together is between two people; the rest take more.
    public var isPair: Bool { friends == 1...1 }

    /// The friends besides you each kind takes.
    public var friends: ClosedRange<Int> {
        switch self {
        case .both: 1...1
        case .week, .duel, .miles, .minutes: 1...9
        case .league, .goal: 2...11
        case .milesGoal, .milesRace: 1...29
        }
    }
}

/// PUT /v1/friends/challenges/{id}'s body.
public struct ChallengeSpecRecord: Codable, Hashable, Sendable {
    public enum Starts: String, Codable, Hashable, Sendable {
        /// Counting everything since Monday.
        case thisWeek = "this_week"
        case now, monday
        /// From `startsOn` to `endsOn`, as the lifter picked them.
        case dates
    }

    /// "chl_" and a ULID, made on the phone so a resend starts nothing new.
    public var id: String
    public var kind: ChallengeKind
    public var friendIDs: [String]
    public var exerciseID: String?
    public var weeks: Int?
    public var starts: Starts
    /// "2026-12-25" and "2026-12-31", for one that starts on dates.
    public var startsOn: String?
    public var endsOn: String?
    public var rematchOf: String?
    /// A miles goal's distance in metres; nil lets the server suggest one.
    public var goalM: Double?
    /// A miles duel judged against each runner's usual week.
    public var even: Bool

    public init(
        id: String, kind: ChallengeKind, friendIDs: [String], exerciseID: String? = nil, weeks: Int? = nil,
        starts: Starts, startsOn: String? = nil, endsOn: String? = nil, rematchOf: String? = nil,
        goalM: Double? = nil, even: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.friendIDs = friendIDs
        self.exerciseID = exerciseID
        self.weeks = weeks
        self.starts = starts
        self.startsOn = startsOn
        self.endsOn = endsOn
        self.rematchOf = rematchOf
        self.goalM = goalM
        self.even = even
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, weeks, starts, even
        case startsOn = "starts_on"
        case endsOn = "ends_on"
        case goalM = "goal_m"
        case friendIDs = "friend_ids"
        case exerciseID = "exercise_id"
        case rematchOf = "rematch_of"
    }

    // Every key is sent, nil ones as null, as the contract requires.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(friendIDs, forKey: .friendIDs)
        try container.encode(exerciseID, forKey: .exerciseID)
        try container.encode(weeks, forKey: .weeks)
        try container.encode(starts, forKey: .starts)
        try container.encode(startsOn, forKey: .startsOn)
        try container.encode(endsOn, forKey: .endsOn)
        try container.encode(rematchOf, forKey: .rematchOf)
        try container.encode(goalM, forKey: .goalM)
        try container.encode(even, forKey: .even)
    }
}

/// One person in a running challenge or an invite.
public struct ChallengeMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, joined, left }

    public var athleteID: String
    public var displayName: String
    public var me: Bool
    public var state: State
    /// Points so far (week, league), pace so far (duel) or whole minutes (minutes); nil for a goal or before it starts.
    public var score: Double?
    /// A duel's gain above the start, in percent.
    public var gainPct: Double?
    /// A duel's level at the start.
    public var level: String?
    /// Days of plan trained and planned so far, for a week, a league or a goal.
    public var trained: Int?
    public var planned: Int?
    /// Working sets done, never past the plan, and planned, for a week between two.
    public var sets: Int?
    public var plannedSets: Int?
    /// Metres run so far in a miles duel or a miles goal.
    public var metres: Double?
    /// Days trained so far in the running week (week, league) or month (goal), "2026-12-16".
    public var days: [String]?
    /// A duel's gain at the end of each week so far, the running week last, in percent.
    public var gainWeeks: [Double]?
    /// A duel's usual gain over its whole length at this member's level, in percent: a pace of 1×.
    public var usualPct: Double?
    /// A league's weeks won so far and season points.
    public var weeksWon: Int?
    public var seasonPoints: Double?
    /// Metres run over a miles race so far, which decides it.
    public var totalM: Double?

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, state, score, level, trained, planned, sets, metres, days
        case plannedSets = "planned_sets"
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case gainPct = "gain_pct"
        case gainWeeks = "gain_weeks"
        case usualPct = "usual_pct"
        case weeksWon = "weeks_won"
        case seasonPoints = "season_points"
        case totalM = "total_m"
    }
}

/// A running challenge, or one waiting on an answer.
public struct ChallengeRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, running }

    public var id: String
    public var kind: ChallengeKind
    public var exerciseID: String?
    /// "2026-12-15".
    public var startsOn: String
    public var endsOn: String
    public var state: State
    public var invitedBy: String
    public var canPause: Bool
    public var members: [ChallengeMemberRecord]
    /// A miles goal's distance in metres.
    public var goalM: Double?
    /// A league's last finished week and its top three.
    public var lastWeek: LastWeekRecord?
    /// Started with more than one friend: each leaves on their own.
    public var several = false

    enum CodingKeys: String, CodingKey {
        case id, kind, state, members, several
        case goalM = "goal_m"
        case lastWeek = "last_week"
        case exerciseID = "exercise_id"
        case startsOn = "starts_on"
        case endsOn = "ends_on"
        case invitedBy = "invited_by"
        case canPause = "can_pause"
    }
}

extension ChallengeRecord {
    /// A copy saved before challenges with several friends doesn't say whether it is one.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        kind = try values.decode(ChallengeKind.self, forKey: .kind)
        exerciseID = try values.decodeIfPresent(String.self, forKey: .exerciseID)
        startsOn = try values.decode(String.self, forKey: .startsOn)
        endsOn = try values.decode(String.self, forKey: .endsOn)
        state = try values.decode(State.self, forKey: .state)
        invitedBy = try values.decode(String.self, forKey: .invitedBy)
        canPause = try values.decode(Bool.self, forKey: .canPause)
        members = try values.decode([ChallengeMemberRecord].self, forKey: .members)
        goalM = try values.decodeIfPresent(Double.self, forKey: .goalM)
        lastWeek = try values.decodeIfPresent(LastWeekRecord.self, forKey: .lastWeek)
        several = try values.decodeIfPresent(Bool.self, forKey: .several) ?? false
    }
}

public enum ChallengeOutcome: String, Codable, Hashable, Sendable { case won, lost, tied }

public enum TrophyKind: String, Codable, Hashable, Sendable, CaseIterable {
    case weekWon = "week_won"
    case duelWon = "duel_won"
    case leagueWeek = "league_week"
    case seasonChampion = "season_champion"
    case goalReached = "goal_reached"
    case rematchWon = "rematch_won"
    case milesWon = "miles_won"
    case milesGoalReached = "miles_goal_reached"
    case milesRaceWon = "miles_race_won"
    /// Every planned day of a challenge week trained, win or lose.
    case planKept = "plan_kept"
    /// Both of you trained your whole plan in a week together.
    case weekTogether = "week_together"
    case cardioWon = "cardio_won"
}

public struct TrophyCountRecord: Codable, Hashable, Sendable, Identifiable {
    public var kind: TrophyKind
    public var count: Int

    public var id: TrophyKind { kind }
}
