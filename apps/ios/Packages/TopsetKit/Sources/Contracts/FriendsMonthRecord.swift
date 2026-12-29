import Foundation

// GET /v1/friends/month's body: packages/schema/src/friendMonth.ts. Ids stay
// strings. Codable both ways, so the phone keeps the last answer and the
// recap opens with it.

/// Friends in last calendar month, with three awards.
public struct FriendsMonthRecord: Codable, Hashable, Sendable {
    /// The lift that rose most, and by how much.
    public struct TopLift: Codable, Hashable, Sendable {
        public var exerciseID: String
        public var gainLb: Double

        public init(exerciseID: String, gainLb: Double) {
            self.exerciseID = exerciseID
            self.gainLb = gainLb
        }

        enum CodingKeys: String, CodingKey {
            case exerciseID = "exercise_id"
            case gainLb = "gain_lb"
        }
    }

    /// One lifter's month; nil where that friend doesn't share it.
    public struct Person: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        public var displayName: String
        public var me: Bool
        public var days: Int?
        public var planned: Int?
        /// Mean percent their lifts' est. max moved, to a tenth.
        public var strengthPct: Double?
        /// Nil from a friend whose weights are yet to show, and in a copy saved before it was sent.
        public var topLift: TopLift?
        public var newBests: Int?
        public var id: String { athleteID }

        public init(
            athleteID: String, displayName: String, me: Bool, days: Int?, planned: Int?, strengthPct: Double?,
            topLift: TopLift? = nil, newBests: Int?
        ) {
            self.athleteID = athleteID
            self.displayName = displayName
            self.me = me
            self.days = days
            self.planned = planned
            self.strengthPct = strengthPct
            self.topLift = topLift
            self.newBests = newBests
        }

        enum CodingKeys: String, CodingKey {
            case me, days, planned
            case athleteID = "athlete_id"
            case displayName = "display_name"
            case strengthPct = "strength_pct"
            case topLift = "top_lift"
            case newBests = "new_bests"
        }
    }

    /// Most of their plan done, most strength gained, most new bests.
    public enum AwardKind: String, Codable, Hashable, Sendable, CaseIterable {
        case consistent, strength, bests
    }

    /// One award; a tie gives it to each lifter tied.
    public struct Award: Codable, Hashable, Sendable {
        public var kind: AwardKind
        public var athleteID: String

        public init(kind: AwardKind, athleteID: String) {
            self.kind = kind
            self.athleteID = athleteID
        }

        enum CodingKeys: String, CodingKey {
            case kind
            case athleteID = "athlete_id"
        }
    }

    /// "2026-11".
    public var month: String
    /// The lifter first, then friends by name. Empty without friends.
    public var people: [Person]
    public var awards: [Award]

    enum CodingKeys: String, CodingKey { case month, people, awards }

    public init(month: String, people: [Person], awards: [Award]) {
        self.month = month
        self.people = people
        self.awards = awards
    }
}

extension FriendsMonthRecord {
    /// Leaves out awards newer than this build.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            month: try values.decode(String.self, forKey: .month),
            people: try values.decode([Person].self, forKey: .people),
            awards: try values.known(Award.self, forKey: .awards))
    }
}
