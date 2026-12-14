import Foundation

/// What a review card draws, computed by the server from a proposal's payload:
/// `DiffItem` in packages/schema/src/audit.ts.
public struct DiffItem: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case added, removed, swapped, updated, reordered, sets, load, skipped
        case dayAdded = "day_added"
        case dayRemoved = "day_removed"
        case dayUpdated = "day_updated"
        case deloadChanged = "deload_changed"
        case weeksChanged = "weeks_changed"
        case progressionChanged = "progression_changed"
        case scheduleChanged = "schedule_changed"
    }

    public var kind: Kind
    /// "Push A · weeks 4–8".
    public var location: String
    public var slotKey: String?
    public var from: String?
    public var to: String?

    public init(kind: Kind, location: String, slotKey: String? = nil, from: String?, to: String?) {
        self.kind = kind
        self.location = location
        self.slotKey = slotKey
        self.from = from
        self.to = to
    }

    enum CodingKeys: String, CodingKey {
        case kind, from, to
        case location = "where"
        case slotKey = "slot_key"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(Kind.self, forKey: .kind)
        location = try container.decode(String.self, forKey: .location)
        slotKey = try container.decodeIfPresent(String.self, forKey: .slotKey)
        from = try container.decodeIfPresent(String.self, forKey: .from)
        to = try container.decodeIfPresent(String.self, forKey: .to)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encode(location, forKey: .location)
        try container.encode(slotKey, forKey: .slotKey)
        try container.encode(from, forKey: .from)
        try container.encode(to, forKey: .to)
    }
}

/// A proposal's diff: version numbers and what changes.
public struct ProposalDiff: Codable, Hashable, Sendable {
    public var fromVersion: Int?
    public var toVersion: Int?
    public var effectiveFromWeek: Int?
    public var items: [DiffItem]
    /// "18 other exercises unchanged · this week unchanged".
    public var unchanged: String?

    public init(
        fromVersion: Int?, toVersion: Int?, effectiveFromWeek: Int?, items: [DiffItem], unchanged: String?
    ) {
        self.fromVersion = fromVersion
        self.toVersion = toVersion
        self.effectiveFromWeek = effectiveFromWeek
        self.items = items
        self.unchanged = unchanged
    }

    enum CodingKeys: String, CodingKey {
        case items, unchanged
        case fromVersion = "from_version"
        case toVersion = "to_version"
        case effectiveFromWeek = "effective_from_week"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fromVersion = try container.decodeIfPresent(Int.self, forKey: .fromVersion)
        toVersion = try container.decodeIfPresent(Int.self, forKey: .toVersion)
        effectiveFromWeek = try container.decodeIfPresent(Int.self, forKey: .effectiveFromWeek)
        items = try container.decode([DiffItem].self, forKey: .items)
        unchanged = try container.decodeIfPresent(String.self, forKey: .unchanged)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fromVersion, forKey: .fromVersion)
        try container.encode(toVersion, forKey: .toVersion)
        try container.encode(effectiveFromWeek, forKey: .effectiveFromWeek)
        try container.encode(items, forKey: .items)
        try container.encode(unchanged, forKey: .unchanged)
    }
}

/// An AI draft as GET /v1/proposals returns it: `Proposal` in
/// packages/schema/src/audit.ts. Nothing reaches the plan until the lifter
/// accepts it. Only the fields the phone shows or acts on are kept.
public struct ProposalRecord: Codable, Hashable, Sendable, Identifiable {
    public enum Status: String, Codable, Hashable, Sendable {
        case pending, accepted, rejected, superseded, stale, withdrawn, expired
    }

    public enum Payload: Hashable, Sendable {
        case newProgram(ProgramSpec)
        case programChange(ProgramChange)
        case sessionAdjustment(SessionAdjustment)
    }

    public var id: ProposalID
    public var createdAt: Date
    /// Always an AI connection: "Claude".
    public var author: Actor
    public var programID: String?
    /// "Swap incline dumbbells for low-incline barbell".
    public var title: String
    public var reason: String
    public var diff: ProposalDiff
    public var status: Status
    public var expiresAt: Date
    public var payload: Payload
    /// Your note when you rejected it, which the AI reads.
    public var decisionNote: String?

    public init(
        id: ProposalID,
        createdAt: Date,
        author: Actor,
        programID: String?,
        title: String,
        reason: String,
        diff: ProposalDiff,
        status: Status,
        expiresAt: Date,
        payload: Payload,
        decisionNote: String? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.author = author
        self.programID = programID
        self.title = title
        self.reason = reason
        self.diff = diff
        self.status = status
        self.expiresAt = expiresAt
        self.payload = payload
        self.decisionNote = decisionNote
    }

    enum CodingKeys: String, CodingKey {
        case id, author, title, reason, diff, status, kind, payload
        case createdAt = "created_at"
        case programID = "program_id"
        case expiresAt = "expires_at"
        case decisionNote = "decision_note"
    }

    private enum Kind: String, Codable {
        case newProgram = "new_program"
        case programChange = "program_change"
        case sessionAdjustment = "session_adjustment"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(ProposalID.self, forKey: .id)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        author = try container.decode(Actor.self, forKey: .author)
        programID = try container.decodeIfPresent(String.self, forKey: .programID)
        title = try container.decode(String.self, forKey: .title)
        reason = try container.decode(String.self, forKey: .reason)
        diff = try container.decode(ProposalDiff.self, forKey: .diff)
        status = try container.decode(Status.self, forKey: .status)
        expiresAt = try container.decode(Date.self, forKey: .expiresAt)
        decisionNote = try container.decodeIfPresent(String.self, forKey: .decisionNote)
        switch try container.decode(Kind.self, forKey: .kind) {
        case .newProgram:
            payload = .newProgram(try container.decode(ProgramSpec.self, forKey: .payload))
        case .programChange:
            payload = .programChange(try container.decode(ProgramChange.self, forKey: .payload))
        case .sessionAdjustment:
            payload = .sessionAdjustment(try container.decode(SessionAdjustment.self, forKey: .payload))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(author, forKey: .author)
        try container.encode(programID, forKey: .programID)
        try container.encode(title, forKey: .title)
        try container.encode(reason, forKey: .reason)
        try container.encode(diff, forKey: .diff)
        try container.encode(status, forKey: .status)
        try container.encode(expiresAt, forKey: .expiresAt)
        try container.encodeIfPresent(decisionNote, forKey: .decisionNote)
        switch payload {
        case .newProgram(let spec):
            try container.encode(Kind.newProgram, forKey: .kind)
            try container.encode(spec, forKey: .payload)
        case .programChange(let change):
            try container.encode(Kind.programChange, forKey: .kind)
            try container.encode(change, forKey: .payload)
        case .sessionAdjustment(let adjustment):
            try container.encode(Kind.sessionAdjustment, forKey: .kind)
            try container.encode(adjustment, forKey: .payload)
        }
    }
}
