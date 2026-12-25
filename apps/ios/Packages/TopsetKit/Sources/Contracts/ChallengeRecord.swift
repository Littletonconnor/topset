import Foundation

// The challenge routes' bodies: packages/schema/src/challenges.ts and
// challengeParts.ts. Ids stay strings. Codable both ways, so the phone keeps
// the last answer and the Friends tab opens with it.

/// A week, a lift duel, a weekly league, a goal together, a miles duel, a miles goal, a miles race,
/// Week together, a week two people play on the same side, a week of cardio minutes, or one of the
/// games: a ball passed on, a bingo card, a sun kept up together, a relay, or sets matched.
public enum ChallengeKind: String, Codable, Hashable, Sendable, CaseIterable {
    case week, duel, league, goal, miles
    case milesGoal = "miles_goal"
    case milesRace = "miles_race"
    case both, minutes, ball, bingo, sun, relay, match

    /// Week together is between two people; the rest take more.
    public var isPair: Bool { friends == 1...1 }

    /// The friends besides you each kind takes.
    public var friends: ClosedRange<Int> {
        switch self {
        case .both: 1...1
        case .week, .duel, .miles, .minutes, .ball, .bingo, .sun, .relay, .match: 1...9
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
    /// A miles duel where whoever usually covers less starts ahead.
    public var headStart: Bool
    /// "Coffee": what it is played for, in a few words; nil for nothing.
    public var playingFor: String?

    public init(
        id: String, kind: ChallengeKind, friendIDs: [String], exerciseID: String? = nil, weeks: Int? = nil,
        starts: Starts, startsOn: String? = nil, endsOn: String? = nil, rematchOf: String? = nil,
        goalM: Double? = nil, even: Bool = false, headStart: Bool = false, playingFor: String? = nil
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
        self.headStart = headStart
        self.playingFor = playingFor
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, weeks, starts, even
        case startsOn = "starts_on"
        case endsOn = "ends_on"
        case goalM = "goal_m"
        case friendIDs = "friend_ids"
        case exerciseID = "exercise_id"
        case rematchOf = "rematch_of"
        case headStart = "head_start"
        case playingFor = "playing_for"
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
        try container.encode(headStart, forKey: .headStart)
        try container.encode(playingFor, forKey: .playingFor)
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
    /// A miles duel where whoever usually covers less started ahead.
    public var headStart = false
    /// "Coffee": what it is played for.
    public var playingFor: String?
    /// Where a game stands; each nil for every other kind and before it starts.
    public var ball: BallRecord?
    /// Bingo's nine squares, from the top left.
    public var card: [BingoSquare]?
    public var sun: SunRecord?
    public var match: MatchRecord?

    enum CodingKeys: String, CodingKey {
        case id, kind, state, members, several, ball, card, sun, match
        case headStart = "head_start"
        case playingFor = "playing_for"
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
        headStart = try values.decodeIfPresent(Bool.self, forKey: .headStart) ?? false
        playingFor = try values.decodeIfPresent(String.self, forKey: .playingFor)
        ball = try values.decodeIfPresent(BallRecord.self, forKey: .ball)
        card = try values.decodeIfPresent([BingoSquare].self, forKey: .card)
        sun = try values.decodeIfPresent(SunRecord.self, forKey: .sun)
        match = try values.decodeIfPresent(MatchRecord.self, forKey: .match)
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
    case ballWon = "ball_won"
    case bingoWon = "bingo_won"
    /// Everyone kept the sun up to the end.
    case sunKept = "sun_kept"
    /// Everyone's leg was done in time.
    case relayFinished = "relay_finished"
    case matchWon = "match_won"
}

public struct TrophyCountRecord: Codable, Hashable, Sendable, Identifiable {
    public var kind: TrophyKind
    public var count: Int

    public var id: TrophyKind { kind }
}
