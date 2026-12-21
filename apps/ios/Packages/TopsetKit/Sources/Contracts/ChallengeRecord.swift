import Foundation

// The challenge routes' bodies: packages/schema/src/challenges.ts and
// challengeParts.ts. Ids stay strings. Codable both ways, so the phone keeps
// the last answer and the Friends tab opens with it.

/// A week, a lift duel, a weekly league, a goal together, a miles duel, a miles goal or a miles race.
public enum ChallengeKind: String, Codable, Hashable, Sendable, CaseIterable {
    case week, duel, league, goal, miles
    case milesGoal = "miles_goal"
    case milesRace = "miles_race"

    /// A week, a duel and a miles duel are between two people; the rest take more.
    public var isPair: Bool { self == .week || self == .duel || self == .miles }

    /// The friends besides you each kind takes.
    public var friends: ClosedRange<Int> {
        switch self {
        case .week, .duel, .miles: 1...1
        case .league, .goal: 2...11
        case .milesGoal, .milesRace: 1...29
        }
    }
}

/// PUT /v1/friends/challenges/{id}'s body.
public struct ChallengeSpecRecord: Codable, Hashable, Sendable {
    public enum Starts: String, Codable, Hashable, Sendable { case now, monday }

    /// "chl_" and a ULID, made on the phone so a resend starts nothing new.
    public var id: String
    public var kind: ChallengeKind
    public var friendIDs: [String]
    public var exerciseID: String?
    public var weeks: Int?
    public var starts: Starts
    public var rematchOf: String?
    /// A miles goal's distance in metres; nil lets the server suggest one.
    public var goalM: Double?
    /// A miles duel judged against each runner's usual week.
    public var even: Bool

    public init(
        id: String, kind: ChallengeKind, friendIDs: [String], exerciseID: String? = nil, weeks: Int? = nil,
        starts: Starts, rematchOf: String? = nil, goalM: Double? = nil, even: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.friendIDs = friendIDs
        self.exerciseID = exerciseID
        self.weeks = weeks
        self.starts = starts
        self.rematchOf = rematchOf
        self.goalM = goalM
        self.even = even
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, weeks, starts, even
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
    /// Points so far (week, league), or pace so far (duel); nil for a goal or before it starts.
    public var score: Double?
    /// A duel's gain above the start, in percent.
    public var gainPct: Double?
    /// A duel's level at the start.
    public var level: String?
    /// Days of plan trained and planned so far, for a week, a league or a goal.
    public var trained: Int?
    public var planned: Int?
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
        case me, state, score, level, trained, planned, metres, days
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

    enum CodingKeys: String, CodingKey {
        case id, kind, state, members
        case goalM = "goal_m"
        case lastWeek = "last_week"
        case exerciseID = "exercise_id"
        case startsOn = "starts_on"
        case endsOn = "ends_on"
        case invitedBy = "invited_by"
        case canPause = "can_pause"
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
}

/// One member's line in a finished challenge.
public struct ResultMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String
    public var me: Bool
    public var score: Double
    /// A duel's gain, or an evened miles duel's percent of the runner's usual week.
    public var gainPct: Double?
    /// Metres run, for a miles duel or a miles goal.
    public var metres: Double?
    public var outcome: ChallengeOutcome
    /// Days trained and planned, and which days ("2026-12-16"), for a week, a
    /// league week or a goal; nil otherwise, and on results stored before they were kept.
    public var trained: Int?
    public var planned: Int?
    public var days: [String]?

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, score, outcome, metres, trained, planned, days
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case gainPct = "gain_pct"
    }
}

/// One finished week, duel, league week, season or goal, stored once by the server.
public struct ChallengeResultRecord: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case week, duel, season, goal, miles
        case leagueWeek = "league_week"
        case milesGoal = "miles_goal"
        case milesWeek = "miles_week"
        case milesRace = "miles_race"
    }

    public var challengeID: String
    public var kind: Kind
    public var exerciseID: String?
    public var from: String
    public var to: String
    /// The reader's outcome; for a goal, won means reached.
    public var outcome: ChallengeOutcome
    public var trophies: [TrophyKind]
    public var members: [ResultMemberRecord]

    /// Unique across results: a league stores one per week and one for the season.
    public var id: String { "\(challengeID):\(kind.rawValue):\(from)" }

    enum CodingKeys: String, CodingKey {
        case kind, from, to, outcome, trophies, members
        case challengeID = "challenge_id"
        case exerciseID = "exercise_id"
    }
}

public struct TrophyCountRecord: Codable, Hashable, Sendable, Identifiable {
    public var kind: TrophyKind
    public var count: Int

    public var id: TrophyKind { kind }
}

/// Wins, losses and ties in weeks, duels and miles duels between two lifters.
public struct HeadToHeadRecord: Codable, Hashable, Sendable {
    public var won: Int
    public var lost: Int
    public var tied: Int

    public init(won: Int, lost: Int, tied: Int) {
        self.won = won
        self.lost = lost
        self.tied = tied
    }
}

/// GET /v1/friends/challenges.
public struct ChallengesRecord: Codable, Hashable, Sendable {
    public var invites: [ChallengeRecord]
    public var running: [ChallengeRecord]
    /// Finished, newest first, the last 12 months.
    public var past: [ChallengeResultRecord]
    public var trophies: [TrophyCountRecord]

    public static let empty = ChallengesRecord(invites: [], running: [], past: [], trophies: [])

    public init(
        invites: [ChallengeRecord], running: [ChallengeRecord], past: [ChallengeResultRecord],
        trophies: [TrophyCountRecord]
    ) {
        self.invites = invites
        self.running = running
        self.past = past
        self.trophies = trophies
    }
}
