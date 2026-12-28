import Foundation

/// PUT /v1/programs/:id: a program as it stands on the phone, with the
/// versions and change-log lines the server hasn't had yet and every
/// override. `ProgramUpload` in packages/schema/src/programSync.ts.
public struct ProgramUpload: Hashable, Sendable, Identifiable {
    public enum Status: String, Codable, Hashable, Sendable {
        case active, inactive, ended
    }

    /// Who made version 1, as the server records it.
    public enum Origin: String, Codable, Hashable, Sendable {
        case built, ai
        case importer = "import"
    }

    public var id: ProgramID
    public var name: String
    public var goal: String
    public var status: Status
    /// The first day of week 1, any weekday, "2026-12-13".
    public var startedOn: String
    public var endedOn: String?
    /// Each time it picked up again after a stop, oldest first.
    public var resumes: [ProgramResume]
    /// Which phase of a longer program it is; nil for a program with one.
    public var phase: ProgramPhase?
    public var origin: Origin
    public var versions: [ProgramVersionRecord]
    public var overrides: [SessionOverrideRecord]
    public var changes: [ProgramChangeRecord]

    /// The most of each list one upload carries.
    public static let limit = 100

    public init(
        id: ProgramID,
        name: String,
        goal: String,
        status: Status,
        startedOn: String,
        endedOn: String?,
        resumes: [ProgramResume] = [],
        phase: ProgramPhase? = nil,
        origin: Origin,
        versions: [ProgramVersionRecord],
        overrides: [SessionOverrideRecord],
        changes: [ProgramChangeRecord]
    ) {
        self.id = id
        self.name = name
        self.goal = goal
        self.status = status
        self.startedOn = startedOn
        self.endedOn = endedOn
        self.resumes = resumes
        self.phase = phase
        self.origin = origin
        self.versions = versions
        self.overrides = overrides
        self.changes = changes
    }
}

extension ProgramUpload: Codable {
    enum CodingKeys: String, CodingKey {
        case id, name, goal, status, origin, versions, overrides, changes, resumes, phase
        case startedOn = "started_on"
        case endedOn = "ended_on"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(ProgramID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        goal = try container.decode(String.self, forKey: .goal)
        status = try container.decode(Status.self, forKey: .status)
        startedOn = try container.decode(String.self, forKey: .startedOn)
        endedOn = try container.decodeIfPresent(String.self, forKey: .endedOn)
        resumes = try container.decodeIfPresent([ProgramResume].self, forKey: .resumes) ?? []
        phase = try container.decodeIfPresent(ProgramPhase.self, forKey: .phase)
        origin = try container.decode(Origin.self, forKey: .origin)
        versions = try container.decode([ProgramVersionRecord].self, forKey: .versions)
        overrides = try container.decode([SessionOverrideRecord].self, forKey: .overrides)
        changes = try container.decode([ProgramChangeRecord].self, forKey: .changes)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(goal, forKey: .goal)
        try container.encode(status, forKey: .status)
        try container.encode(startedOn, forKey: .startedOn)
        try container.encode(endedOn, forKey: .endedOn)
        try container.encode(resumes, forKey: .resumes)
        try container.encode(phase, forKey: .phase)
        try container.encode(origin, forKey: .origin)
        try container.encode(versions, forKey: .versions)
        try container.encode(overrides, forKey: .overrides)
        try container.encode(changes, forKey: .changes)
    }
}
