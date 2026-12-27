import Foundation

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
    /// The distance in metres of first to a distance, or of a miles goal, where nil lets the server suggest one.
    public var goalM: Double?
    /// Push-ups to get to, or 13, 26 or 52 cards.
    public var target: Int?
    /// The weight most reps are done at.
    public var loadLb: Double?
    /// A miles duel judged against each runner's usual week.
    public var even: Bool
    /// A miles duel where whoever usually covers less starts ahead.
    public var headStart: Bool
    /// "Coffee": what it is played for, in a few words; nil for nothing.
    public var playingFor: String?

    public init(
        id: String, kind: ChallengeKind, friendIDs: [String], exerciseID: String? = nil, weeks: Int? = nil,
        starts: Starts, startsOn: String? = nil, endsOn: String? = nil, rematchOf: String? = nil,
        goalM: Double? = nil, target: Int? = nil, loadLb: Double? = nil, even: Bool = false, headStart: Bool = false,
        playingFor: String? = nil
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
        self.target = target
        self.loadLb = loadLb
        self.even = even
        self.headStart = headStart
        self.playingFor = playingFor
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, weeks, starts, even, target
        case loadLb = "load_lb"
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
        try container.encode(target, forKey: .target)
        try container.encode(loadLb, forKey: .loadLb)
        try container.encode(even, forKey: .even)
        try container.encode(headStart, forKey: .headStart)
        try container.encode(playingFor, forKey: .playingFor)
    }
}
