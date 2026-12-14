import Foundation

/// A frozen version of a program's plan as it travels between the phone and
/// the API: `ProgramVersionUpload` in packages/schema/src/programSync.ts. The
/// server's full `ProgramVersion` decodes into it too; of its row fields only
/// `created_by` is read, and nothing of it is sent back.
public struct ProgramVersionRecord: Hashable, Sendable {
    public var id: VersionID
    /// 1, 2, 3 …
    public var number: Int
    public var parentVersionID: VersionID?
    public var weeks: Int
    public var deload: PlanDeload?
    public var ramp: Bool
    public var schedule: PlanSchedule
    public var progression: PlanProgression
    public var effectiveFromWeek: Int
    /// The AI's reason, when an AI made it.
    public var reason: String?
    public var proposalID: ProposalID?
    public var editedByUser: Bool
    public var days: [ProgramDay]
    public var createdAt: Date
    /// Who made the content, from the server: the AI behind an accepted draft. nil in an upload.
    public var createdBy: Actor?

    public init(
        id: VersionID,
        number: Int,
        parentVersionID: VersionID?,
        plan: ProgramSpec,
        effectiveFromWeek: Int,
        reason: String?,
        proposalID: ProposalID?,
        editedByUser: Bool,
        createdAt: Date,
        createdBy: Actor? = nil
    ) {
        self.id = id
        self.number = number
        self.parentVersionID = parentVersionID
        weeks = plan.weeks
        deload = plan.deload
        ramp = plan.ramp
        schedule = plan.schedule
        progression = plan.progression
        self.effectiveFromWeek = effectiveFromWeek
        self.reason = reason
        self.proposalID = proposalID
        self.editedByUser = editedByUser
        days = plan.days
        self.createdAt = createdAt
        self.createdBy = createdBy
    }

    /// The plan it holds, under a program's name and goal.
    public func plan(name: String, goal: String, startOn: String?) -> ProgramSpec {
        ProgramSpec(
            name: name, goal: goal, weeks: weeks, startOn: startOn, deload: deload, ramp: ramp,
            schedule: schedule, progression: progression,
            days: days)
    }
}

extension ProgramVersionRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, number, weeks, deload, ramp, schedule, progression, reason, days
        case parentVersionID = "parent_version_id"
        case effectiveFromWeek = "effective_from_week"
        case proposalID = "proposal_id"
        case editedByUser = "edited_by_user"
        case createdAt = "created_at"
        case createdBy = "created_by"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(VersionID.self, forKey: .id)
        number = try container.decode(Int.self, forKey: .number)
        parentVersionID = try container.decodeIfPresent(VersionID.self, forKey: .parentVersionID)
        weeks = try container.decode(Int.self, forKey: .weeks)
        deload = try container.decodeIfPresent(PlanDeload.self, forKey: .deload)
        ramp = try container.decodeIfPresent(Bool.self, forKey: .ramp) ?? false
        schedule = try container.decodeIfPresent(PlanSchedule.self, forKey: .schedule) ?? .setDays
        progression = try container.decode(PlanProgression.self, forKey: .progression)
        effectiveFromWeek = try container.decode(Int.self, forKey: .effectiveFromWeek)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        proposalID = try container.decodeIfPresent(ProposalID.self, forKey: .proposalID)
        editedByUser = try container.decode(Bool.self, forKey: .editedByUser)
        days = try container.decode([ProgramDay].self, forKey: .days)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        createdBy = try container.decodeIfPresent(Actor.self, forKey: .createdBy)
    }

    /// Every nullable field is written, as null when empty: the schema requires the key.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(number, forKey: .number)
        try container.encode(parentVersionID, forKey: .parentVersionID)
        try container.encode(weeks, forKey: .weeks)
        try container.encode(deload, forKey: .deload)
        try container.encode(ramp, forKey: .ramp)
        try container.encode(schedule, forKey: .schedule)
        try container.encode(progression, forKey: .progression)
        try container.encode(effectiveFromWeek, forKey: .effectiveFromWeek)
        try container.encode(reason, forKey: .reason)
        try container.encode(proposalID, forKey: .proposalID)
        try container.encode(editedByUser, forKey: .editedByUser)
        try container.encode(days, forKey: .days)
        try container.encode(createdAt, forKey: .createdAt)
    }
}
