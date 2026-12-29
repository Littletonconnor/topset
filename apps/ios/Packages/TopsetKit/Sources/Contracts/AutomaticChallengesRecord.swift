import Foundation

// GET /v1/friends/automatic's body: packages/schema/src/automaticChallenges.ts.
// Ids stay strings. Codable both ways, so the phone keeps the last answer.

/// The challenges that start themselves every week or month, and the months the lifter won.
public struct AutomaticChallengesRecord: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable, CaseIterable {
        case plan, miles, minutes
        case fastestMile = "fastest_mile"
        case newBests = "new_bests"

        /// The cup a month of it gives.
        public var trophy: TrophyKind {
            switch self {
            case .plan: .planWon
            case .miles: .milesWon
            case .minutes: .cardioWon
            case .fastestMile: .fastestMileWon
            case .newBests: .bestsWon
            }
        }
    }

    public enum Every: String, Codable, Hashable, Sendable { case week, month }

    public struct Standing: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        public var displayName: String
        public var me: Bool
        /// 1 for the best, shared by those tied; nil for someone who hasn't trained in it.
        public var place: Int?
        /// Sets of their plan, metres, minutes, seconds or new bests; nil with nothing yet.
        public var score: Double?
        /// The sets their plan has.
        public var planned: Int?
        /// Weeks won this month so far.
        public var weeksWon: Int
        public var id: String { athleteID }

        public init(
            athleteID: String, displayName: String, me: Bool, place: Int?, score: Double?, planned: Int? = nil,
            weeksWon: Int = 0
        ) {
            self.athleteID = athleteID
            self.displayName = displayName
            self.me = me
            self.place = place
            self.score = score
            self.planned = planned
            self.weeksWon = weeksWon
        }

        enum CodingKeys: String, CodingKey {
            case me, place, score, planned
            case athleteID = "athlete_id"
            case displayName = "display_name"
            case weeksWon = "weeks_won"
        }
    }

    /// One week or month, the best first.
    public struct Period: Codable, Hashable, Sendable {
        public var from: String
        public var to: String
        public var standings: [Standing]

        public init(from: String, to: String, standings: [Standing]) {
            self.from = from
            self.to = to
            self.standings = standings
        }
    }

    public struct Challenge: Codable, Hashable, Sendable, Identifiable {
        public var kind: Kind
        public var every: Every
        public var on: Bool
        /// The lifter has turned it on, or said no to a friend's.
        public var answered: Bool
        /// The first day that counts; nil while it is off.
        public var startsOn: String?
        /// Friends who have it on, the first to first.
        public var friends: [String]
        public var now: Period?
        /// The one before, once it has a result.
        public var last: Period?
        public var id: Kind { kind }

        public init(
            kind: Kind, every: Every, on: Bool, answered: Bool, startsOn: String? = nil, friends: [String] = [],
            now: Period? = nil, last: Period? = nil
        ) {
            self.kind = kind
            self.every = every
            self.on = on
            self.answered = answered
            self.startsOn = startsOn
            self.friends = friends
            self.now = now
            self.last = last
        }

        enum CodingKeys: String, CodingKey {
            case kind, every, on, answered, friends, now, last
            case startsOn = "starts_on"
        }
    }

    /// A month the lifter won.
    public struct Win: Codable, Hashable, Sendable, Identifiable {
        public var kind: Kind
        /// "2027-01-01".
        public var month: String
        /// Weeks won of the weeks with a result; nil for a monthly one.
        public var weeksWon: Int?
        public var weeks: Int?
        /// The seconds or new bests that won it.
        public var score: Double?
        public var id: String { "automatic:\(kind.rawValue):\(month)" }

        public init(kind: Kind, month: String, weeksWon: Int? = nil, weeks: Int? = nil, score: Double? = nil) {
            self.kind = kind
            self.month = month
            self.weeksWon = weeksWon
            self.weeks = weeks
            self.score = score
        }

        enum CodingKeys: String, CodingKey {
            case kind, month, weeks, score
            case weeksWon = "weeks_won"
        }
    }

    /// All five, always in the same order. Empty before the first read.
    public var challenges: [Challenge]
    /// Newest first.
    public var wins: [Win]

    public init(challenges: [Challenge], wins: [Win] = []) {
        self.challenges = challenges
        self.wins = wins
    }

    /// All five off, for a phone that hasn't read them yet.
    public static let off = Self(
        challenges: Kind.allCases.map {
            Challenge(
                kind: $0, every: $0 == .fastestMile || $0 == .newBests ? .month : .week, on: false, answered: true)
        })

    public subscript(_ kind: Kind) -> Challenge? { challenges.first { $0.kind == kind } }

    /// With one turned on or off by the lifter: where it stands is read again once the server has heard.
    public func setting(_ kind: Kind, on: Bool, startsOn: String?) -> Self {
        var set = self
        for index in set.challenges.indices where set.challenges[index].kind == kind {
            set.challenges[index].on = on
            set.challenges[index].answered = true
            set.challenges[index].startsOn = on ? startsOn : nil
            (set.challenges[index].now, set.challenges[index].last) = (nil, nil)
        }
        return set
    }

    /// Without someone who is no longer a friend.
    public func without(_ athleteID: String) -> Self {
        var kept = self
        for index in kept.challenges.indices {
            kept.challenges[index].friends.removeAll { $0 == athleteID }
            kept.challenges[index].now?.standings.removeAll { $0.athleteID == athleteID }
            kept.challenges[index].last?.standings.removeAll { $0.athleteID == athleteID }
        }
        return kept
    }
}

extension AutomaticChallengesRecord {
    enum CodingKeys: String, CodingKey { case challenges, wins }

    /// Leaves out the kinds newer than this build, and the months won in them.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            challenges: try values.known(Challenge.self, forKey: .challenges),
            wins: try values.known(Win.self, forKey: .wins))
    }
}
