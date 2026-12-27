import Foundation

/// One person in a running challenge or an invite.
public struct ChallengeMemberRecord: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable { case invited, joined, left }

    public var athleteID: String
    public var displayName: String
    public var me: Bool
    public var state: State
    /// Points so far (week, league), pace so far (duel), whole minutes (minutes), push-ups or reps, or the seconds of a
    /// hang, a deck or a mile; nil for a goal, before it starts and before someone's first go.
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
    /// The side of the rope, 0 or 1, in a week with several friends.
    public var side: Int?
    /// Metres a miles duel with a head start began them with.
    public var headStartM: Double?
    /// Bingo's squares ticked, 0 to 8 from the top left, and the first three in a row.
    public var squares: [Int]?
    public var line: [Int]?
    /// A relay's leg in metres, and whether they carry the baton now.
    public var legM: Double?
    public var baton = false
    /// Letters taken in Match me, 0 to 4, what the call comes to for them, and their answer.
    public var letters: Int?
    public var target: Int?
    public var answer: MatchAnswer?
    /// The best they have done of each move.
    public var bests: [MatchBestRecord]?

    public enum MatchAnswer: String, Codable, Hashable, Sendable { case match, letter }

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case me, state, score, level, trained, planned, sets, metres, days, side
        case squares, line, baton, letters, target, answer, bests
        case headStartM = "head_start_m"
        case legM = "leg_m"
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

extension ChallengeMemberRecord {
    /// A copy saved before relays has no baton in it.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        athleteID = try values.decode(String.self, forKey: .athleteID)
        displayName = try values.decode(String.self, forKey: .displayName)
        me = try values.decode(Bool.self, forKey: .me)
        state = try values.decode(State.self, forKey: .state)
        score = try values.decodeIfPresent(Double.self, forKey: .score)
        gainPct = try values.decodeIfPresent(Double.self, forKey: .gainPct)
        level = try values.decodeIfPresent(String.self, forKey: .level)
        trained = try values.decodeIfPresent(Int.self, forKey: .trained)
        planned = try values.decodeIfPresent(Int.self, forKey: .planned)
        sets = try values.decodeIfPresent(Int.self, forKey: .sets)
        plannedSets = try values.decodeIfPresent(Int.self, forKey: .plannedSets)
        metres = try values.decodeIfPresent(Double.self, forKey: .metres)
        days = try values.decodeIfPresent([String].self, forKey: .days)
        gainWeeks = try values.decodeIfPresent([Double].self, forKey: .gainWeeks)
        usualPct = try values.decodeIfPresent(Double.self, forKey: .usualPct)
        weeksWon = try values.decodeIfPresent(Int.self, forKey: .weeksWon)
        seasonPoints = try values.decodeIfPresent(Double.self, forKey: .seasonPoints)
        totalM = try values.decodeIfPresent(Double.self, forKey: .totalM)
        side = try values.decodeIfPresent(Int.self, forKey: .side)
        headStartM = try values.decodeIfPresent(Double.self, forKey: .headStartM)
        squares = try values.decodeIfPresent([Int].self, forKey: .squares)
        line = try values.decodeIfPresent([Int].self, forKey: .line)
        legM = try values.decodeIfPresent(Double.self, forKey: .legM)
        baton = try values.decodeIfPresent(Bool.self, forKey: .baton) ?? false
        letters = try values.decodeIfPresent(Int.self, forKey: .letters)
        target = try values.decodeIfPresent(Int.self, forKey: .target)
        answer = try values.decodeIfPresent(MatchAnswer.self, forKey: .answer)
        bests = try values.decodeIfPresent([MatchBestRecord].self, forKey: .bests)
    }
}
