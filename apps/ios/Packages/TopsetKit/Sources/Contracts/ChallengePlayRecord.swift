import Foundation

// Where each game between friends stands, and the plays a lifter makes in
// one: packages/schema/src/challengeGames.ts.

/// What ticks a bingo square off.
public enum BingoSquare: String, Codable, Hashable, Sendable, CaseIterable {
    case workout
    case cardio30 = "cardio_30"
    case newBest = "new_best"
    case twoMiles = "two_miles"
    case twoInThree = "two_in_three"
    case before9 = "before_9"
    case newExercise = "new_exercise"
    case weekend
    case backToBack = "back_to_back"
    case cardioTwice = "cardio_twice"
    case sets15 = "sets_15"
    case threeWorkouts = "three_workouts"
    case after6 = "after_6"
}

/// The bodyweight sets a call can be: reps, or seconds for a hold. Each is an exercise in the catalog.
public enum MatchMove: String, Codable, Hashable, Sendable, CaseIterable {
    case pushUp = "push-up"
    case squat = "bodyweight-squat"
    case plank
    case wallSit = "wall-sit"

    /// Counted in seconds, not reps.
    public var isHeld: Bool { self == .plank || self == .wallSit }
}

/// The most someone has done of a move.
public struct MatchBestRecord: Codable, Hashable, Sendable {
    public var move: MatchMove
    public var best: Int
}

/// Who has the ball. Whoever holds it at the end loses.
public struct BallRecord: Codable, Hashable, Sendable {
    public var holderID: String
    /// Who threw it to them; nil for the one it started with.
    public var fromID: String?
    public var since: Date
    /// The holder has trained since, so they can throw it on.
    public var canThrow: Bool
    /// Whom the holder can throw it to.
    public var toIDs: [String]

    enum CodingKeys: String, CodingKey {
        case since
        case holderID = "holder_id"
        case fromID = "from_id"
        case canThrow = "can_throw"
        case toIDs = "to_ids"
    }
}

/// How high the sun is, from 0 at the hills to 1 at the top of the sky.
public struct SunRecord: Codable, Hashable, Sendable {
    public var height: Double
    /// Where it will be once tonight has passed.
    public var byMorning: Double
    /// How much one more workout lifts it.
    public var lift: Double
    /// "2026-12-24", the day it went down; nil while it is up.
    public var setOn: String?

    enum CodingKeys: String, CodingKey {
        case height, lift
        case byMorning = "by_morning"
        case setOn = "set_on"
    }
}

/// Whose call it is in Match me, and what was called.
public struct MatchRecord: Codable, Hashable, Sendable {
    /// Counts up with each call.
    public var round: Int
    public var callerID: String
    /// Nil while the call is waited for.
    public var move: MatchMove?
    /// What the caller did: reps, or seconds for a hold.
    public var amount: Int?
    /// When the call or the answers are due; nil once it is over.
    public var dueAt: Date?

    enum CodingKeys: String, CodingKey {
        case round, move, amount
        case callerID = "caller_id"
        case dueAt = "due_at"
    }
}

/// Who got to the target first, and when.
public struct FirstThereRecord: Codable, Hashable, Sendable {
    public var id: String
    public var at: Date
}

/// A card in the deck: its suit says what to do and its reps how many.
public struct PlayingCardRecord: Codable, Hashable, Sendable {
    public enum Suit: String, Codable, Hashable, Sendable, CaseIterable { case hearts, spades, diamonds, clubs }

    public var suit: Suit
    /// 1 for an ace, 11 to 13 for a jack, queen and king.
    public var rank: Int
    /// The number on it, 10 for a face card and 11 for an ace.
    public var reps: Int
}

/// POST /v1/friends/challenges/{id}/play's body. Sending the same play again changes nothing.
public enum ChallengePlayRecord: Encodable, Hashable, Sendable {
    /// Throws the ball to a friend, once the lifter has trained.
    case toss(to: String)
    /// Calls a set the lifter has just done: reps, or seconds for a hold.
    case call(round: Int, move: MatchMove, amount: Int)
    /// The lifter has done their share of the call.
    case match(round: Int)
    /// The lifter takes the letter instead.
    case letter(round: Int)
    /// What the lifter just did in a challenge counted on trust, or takes it back.
    case go(ChallengeGo)

    enum CodingKeys: String, CodingKey { case kind, to, round, move, amount, reps, seconds, at }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .toss(let friend):
            try container.encode("throw", forKey: .kind)
            try container.encode(friend, forKey: .to)
        case .call(let round, let move, let amount):
            try container.encode("call", forKey: .kind)
            try container.encode(round, forKey: .round)
            try container.encode(move, forKey: .move)
            try container.encode(amount, forKey: .amount)
        case .match(let round):
            try container.encode("match", forKey: .kind)
            try container.encode(round, forKey: .round)
        case .letter(let round):
            try container.encode("letter", forKey: .kind)
            try container.encode(round, forKey: .round)
        case .go(let go):
            try container.encode(go.kind.rawValue, forKey: .kind)
            try container.encode(go.at, forKey: .at)
            switch go.kind {
            case .add: try container.encode(go.amount, forKey: .reps)
            case .hang, .deck: try container.encode(go.amount, forKey: .seconds)
            case .undo: break
            }
        }
    }
}
