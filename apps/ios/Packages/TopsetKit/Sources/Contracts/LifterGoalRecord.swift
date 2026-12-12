import Foundation

/// A target the lifter set, drawn by Home's Goal widget, as PUT /v1/goals/{id}
/// takes it: `LifterGoalSpec` in packages/schema/src/lifterGoal.ts. An AI
/// never writes one; the lifter sets it, or taps Track this goal.
public struct LifterGoalRecord: Codable, Hashable, Sendable, Identifiable {
    /// An estimated max on one lift (`exerciseID` set), or a bodyweight.
    public struct Target: Codable, Hashable, Sendable {
        /// "e1rm" or "bodyweight".
        public var kind: String
        public var exerciseID: String?
        public var loadLb: Double

        public init(kind: String, exerciseID: String?, loadLb: Double) {
            self.kind = kind
            self.exerciseID = exerciseID
            self.loadLb = loadLb
        }

        enum CodingKeys: String, CodingKey {
            case kind
            case exerciseID = "exercise_id"
            case loadLb = "load_lb"
        }

        /// The bodyweight form has no exercise key at all.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(kind, forKey: .kind)
            try container.encodeIfPresent(exerciseID, forKey: .exerciseID)
            try container.encode(loadLb, forKey: .loadLb)
        }
    }

    public enum Status: String, Codable, Hashable, Sendable {
        case active
        case reached
        case removed
    }

    public var id: LifterGoalID
    public var target: Target
    /// The lifter's own date, "2027-03-01", or nil for no date.
    public var by: String?
    public var status: Status
    public var reachedAt: Date?

    public init(id: LifterGoalID, target: Target, by: String?, status: Status, reachedAt: Date?) {
        self.id = id
        self.target = target
        self.by = by
        self.status = status
        self.reachedAt = reachedAt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case target
        case by
        case status
        case reachedAt = "reached_at"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(LifterGoalID.self, forKey: .id)
        target = try container.decode(Target.self, forKey: .target)
        by = try container.decodeIfPresent(String.self, forKey: .by)
        status = try container.decode(Status.self, forKey: .status)
        reachedAt = try container.decodeIfPresent(Date.self, forKey: .reachedAt)
    }

    /// Keys are never dropped: a goal with no date sends `"by": null`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(target, forKey: .target)
        try container.encode(by, forKey: .by)
        try container.encode(status, forKey: .status)
        try container.encode(reachedAt, forKey: .reachedAt)
    }
}

/// GET /v1/goals.
public struct LifterGoalList: Codable, Sendable {
    public var goals: [LifterGoalRecord]
}
