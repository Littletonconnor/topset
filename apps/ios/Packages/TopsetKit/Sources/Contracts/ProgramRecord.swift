import Foundation

/// GET /v1/programs: one program with all its versions and overrides, for a
/// phone restoring or catching up. `ProgramRecord` in packages/schema.
public struct ProgramRecord: Decodable, Hashable, Sendable {
    /// The program's own row. Drafts never arrive here.
    public struct Header: Decodable, Hashable, Sendable {
        public var id: ProgramID
        public var name: String
        public var goal: String
        public var status: ProgramUpload.Status
        public var startedOn: String?
        public var endedOn: String?
        /// Each time it picked up again after a stop; nil from a server that doesn't keep them.
        public var resumes: [ProgramResume]?
        /// Which phase of a longer program it is; nil for a program with one.
        public var phase: ProgramPhase?
        public var origin: ProgramUpload.Origin
        public var createdAt: Date
        /// Who made the program: the AI that drafted it, or the lifter.
        public var createdBy: Actor?

        public init(
            id: ProgramID, name: String, goal: String, status: ProgramUpload.Status, startedOn: String?,
            endedOn: String?, resumes: [ProgramResume]? = nil, phase: ProgramPhase? = nil,
            origin: ProgramUpload.Origin, createdAt: Date, createdBy: Actor? = nil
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
            self.createdAt = createdAt
            self.createdBy = createdBy
        }

        enum CodingKeys: String, CodingKey {
            case id, name, goal, status, origin, resumes, phase
            case startedOn = "started_on"
            case endedOn = "ended_on"
            case createdAt = "created_at"
            case createdBy = "created_by"
        }
    }

    public var program: Header
    /// Oldest first.
    public var versions: [ProgramVersionRecord]
    /// Deleted ones included, so the phone learns of an undo.
    public var overrides: [SessionOverrideRecord]

    public init(program: Header, versions: [ProgramVersionRecord], overrides: [SessionOverrideRecord]) {
        self.program = program
        self.versions = versions
        self.overrides = overrides
    }
}

/// GET /v1/programs.
public struct ProgramList: Decodable, Sendable {
    public var programs: [ProgramRecord]
}
