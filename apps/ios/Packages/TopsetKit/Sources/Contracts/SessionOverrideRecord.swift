import Foundation

/// One planned session changed for one week only, as the phone sends it and
/// reads it back: `SessionOverrideUpload` in packages/schema. Undo sends it
/// again with `deletedAt` set.
public struct SessionOverrideRecord: Hashable, Sendable, Identifiable {
    public var id: SessionOverrideID
    /// The program week, 1-based.
    public var week: Int
    public var dayKey: String
    public var changes: [AdjustOp]
    /// The accepted session adjustment it came from; nil for the lifter's own.
    public var proposalID: ProposalID?
    public var createdAt: Date
    public var deletedAt: Date?

    public init(
        id: SessionOverrideID,
        week: Int,
        dayKey: String,
        changes: [AdjustOp],
        proposalID: ProposalID?,
        createdAt: Date,
        deletedAt: Date?
    ) {
        self.id = id
        self.week = week
        self.dayKey = dayKey
        self.changes = changes
        self.proposalID = proposalID
        self.createdAt = createdAt
        self.deletedAt = deletedAt
    }
}

extension SessionOverrideRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, week, changes
        case dayKey = "day_key"
        case proposalID = "proposal_id"
        case createdAt = "created_at"
        case deletedAt = "deleted_at"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(SessionOverrideID.self, forKey: .id)
        week = try container.decode(Int.self, forKey: .week)
        dayKey = try container.decode(String.self, forKey: .dayKey)
        changes = try container.decode([AdjustOp].self, forKey: .changes)
        proposalID = try container.decodeIfPresent(ProposalID.self, forKey: .proposalID)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(week, forKey: .week)
        try container.encode(dayKey, forKey: .dayKey)
        try container.encode(changes, forKey: .changes)
        try container.encode(proposalID, forKey: .proposalID)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(deletedAt, forKey: .deletedAt)
    }
}
