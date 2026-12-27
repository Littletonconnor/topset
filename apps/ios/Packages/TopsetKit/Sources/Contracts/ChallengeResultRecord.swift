import Foundation

/// One member's line in a finished challenge.
public struct ResultMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String
    public var me: Bool
    /// As a running challenge's: whole minutes for cardio minutes; 0 for someone who never had a go.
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
    /// Working sets done and planned, for a week between two; nil on results stored before races counted sets.
    public var sets: Int?
    public var plannedSets: Int?
    /// As a running challenge's: the side of the rope, a head start, bingo squares, a relay's leg and letters.
    public var side: Int?
    public var headStartM: Double?
    public var squares: [Int]?
    public var line: [Int]?
    public var legM: Double?
    public var letters: Int?

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, score, outcome, metres, trained, planned, days, sets, side, squares, line, letters
        case headStartM = "head_start_m"
        case legM = "leg_m"
        case plannedSets = "planned_sets"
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
        case both, minutes, ball, bingo, sun, relay, match, deck, hang
        case pushUps = "push_ups"
        case mostReps = "most_reps"
        case fastestMile = "fastest_mile"
        case firstMiles = "first_miles"
    }

    public var challengeID: String
    public var kind: Kind
    public var exerciseID: String?
    public var from: String
    public var to: String
    /// The reader's outcome; for a goal, the sun or a relay, won means everyone did it.
    public var outcome: ChallengeOutcome
    public var trophies: [TrophyKind]
    public var members: [ResultMemberRecord]
    /// Started with more than one friend.
    public var several = false
    /// "Coffee": what it was played for.
    public var playingFor: String?
    /// What it was to: a distance in metres, push-ups or cards, and the weight most reps were done at.
    public var goalM: Double?
    public var target: Int?
    public var loadLb: Double?
    /// Bingo's nine squares, from the top left.
    public var card: [BingoSquare]?

    /// Unique across results: a league stores one per week and one for the season.
    public var id: String { "\(challengeID):\(kind.rawValue):\(from)" }

    enum CodingKeys: String, CodingKey {
        case kind, from, to, outcome, trophies, members, several, card, target
        case goalM = "goal_m"
        case loadLb = "load_lb"
        case playingFor = "playing_for"
        case challengeID = "challenge_id"
        case exerciseID = "exercise_id"
    }
}

extension ChallengeResultRecord {
    /// A copy saved before challenges with several friends doesn't say whether it was one.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        challengeID = try values.decode(String.self, forKey: .challengeID)
        kind = try values.decode(Kind.self, forKey: .kind)
        exerciseID = try values.decodeIfPresent(String.self, forKey: .exerciseID)
        from = try values.decode(String.self, forKey: .from)
        to = try values.decode(String.self, forKey: .to)
        outcome = try values.decode(ChallengeOutcome.self, forKey: .outcome)
        trophies = try values.decode([TrophyKind].self, forKey: .trophies)
        members = try values.decode([ResultMemberRecord].self, forKey: .members)
        several = try values.decodeIfPresent(Bool.self, forKey: .several) ?? false
        playingFor = try values.decodeIfPresent(String.self, forKey: .playingFor)
        goalM = try values.decodeIfPresent(Double.self, forKey: .goalM)
        target = try values.decodeIfPresent(Int.self, forKey: .target)
        loadLb = try values.decodeIfPresent(Double.self, forKey: .loadLb)
        card = try values.decodeIfPresent([BingoSquare].self, forKey: .card)
    }
}
