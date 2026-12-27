import Foundation

// The challenge routes' bodies: packages/schema/src/challenges.ts and
// challengeParts.ts. Ids stay strings. Codable both ways, so the phone keeps
// the last answer and the Friends tab opens with it.

/// A week, a lift duel, a weekly league, a goal together, a miles duel, a miles goal, a miles race,
/// Week together, a week two people play on the same side, a week of cardio minutes, or one of the
/// games: a ball passed on, a bingo card, a sun kept up together, a relay, or sets matched. Then the
/// ones named by their rule: first to so many push-ups or miles, the most reps at a weight, a deck of
/// cards, the longest hang and the fastest mile.
public enum ChallengeKind: String, Codable, Hashable, Sendable, CaseIterable {
    case week, duel, league, goal, miles
    case milesGoal = "miles_goal"
    case milesRace = "miles_race"
    case both, minutes, ball, bingo, sun, relay, match, deck, hang
    case pushUps = "push_ups"
    case mostReps = "most_reps"
    case fastestMile = "fastest_mile"
    case firstMiles = "first_miles"

    /// Week together is between two people; the rest take more.
    public var isPair: Bool { friends == 1...1 }

    /// The friends besides you each kind takes.
    public var friends: ClosedRange<Int> {
        switch self {
        case .both: 1...1
        case .week, .duel, .miles, .minutes, .ball, .bingo, .sun, .relay, .match, .pushUps, .mostReps, .deck, .hang,
            .fastestMile, .firstMiles:
            1...9
        case .league, .goal: 2...11
        case .milesGoal, .milesRace: 1...29
        }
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
    /// The day one still waiting begins with whoever is in; nil once it has begun.
    public var answerBy: String?
    public var state: State
    public var invitedBy: String
    public var canPause: Bool
    public var members: [ChallengeMemberRecord]
    /// The distance in metres of a miles goal, or of first to a distance.
    public var goalM: Double?
    /// Push-ups to get to, or the cards in the deck.
    public var target: Int?
    /// The weight most reps are done at.
    public var loadLb: Double?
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
    /// Who got to the target first; nil until someone does.
    public var first: FirstThereRecord?
    /// The deck everyone turns over, in its order.
    public var deck: [PlayingCardRecord]?

    enum CodingKeys: String, CodingKey {
        case id, kind, state, members, several, ball, card, sun, match, target, first, deck
        case loadLb = "load_lb"
        case headStart = "head_start"
        case playingFor = "playing_for"
        case goalM = "goal_m"
        case lastWeek = "last_week"
        case exerciseID = "exercise_id"
        case startsOn = "starts_on"
        case endsOn = "ends_on"
        case answerBy = "answer_by"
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
        answerBy = try values.decodeIfPresent(String.self, forKey: .answerBy)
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
        target = try values.decodeIfPresent(Int.self, forKey: .target)
        loadLb = try values.decodeIfPresent(Double.self, forKey: .loadLb)
        first = try values.decodeIfPresent(FirstThereRecord.self, forKey: .first)
        deck = try values.decodeIfPresent([PlayingCardRecord].self, forKey: .deck)
    }
}

public enum ChallengeOutcome: String, Codable, Hashable, Sendable { case won, lost, tied }
