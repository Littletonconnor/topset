import Foundation

// One workout as the API stores it: `Session` in packages/schema/src/log.ts.
// Hand-written until `pnpm gen` writes Contracts from the Zod schemas (RFC
// 0009); keep field names and nullability identical. Nullable fields encode
// as null rather than being left out, because the schema requires the key.

/// The fields every user row carries for attribution and sync.
public struct RowMeta: Hashable, Sendable {
    public var athleteId: AthleteID
    public var createdAt: Date
    public var createdBy: Actor
    public var updatedAt: Date
    public var updatedBy: Actor
    /// Increases on each write; sync pushes are based on it.
    public var rev: Int
    public var deletedAt: Date?

    public init(athleteId: AthleteID, createdAt: Date, updatedAt: Date, rev: Int, deletedAt: Date? = nil) {
        self.athleteId = athleteId
        self.createdAt = createdAt
        self.createdBy = .you
        self.updatedAt = updatedAt
        self.updatedBy = .you
        self.rev = rev
        self.deletedAt = deletedAt
    }
}

public struct SessionRecord: Codable, Hashable, Sendable {
    public enum Status: String, Codable, Sendable {
        case inProgress = "in_progress"
        case completed
        case discarded
    }

    public enum Source: String, Codable, Sendable {
        case app, watch, agent, `import`, health
    }

    public var id: SessionID
    public var meta: RowMeta
    /// The day's name, or "Workout" when ad hoc.
    public var name: String
    public var programId: String?
    public var versionId: String?
    public var dayKey: String?
    public var week: Int?
    public var status: Status
    /// "2026-12-02", in `tz`, so Monday's workout stays Monday after travel.
    public var localDate: String
    public var tz: String
    public var startedAt: Date?
    public var endedAt: Date?
    public var pausedS: Int
    public var source: Source
    public var bodyweightLb: Double?
    public var note: String?
    /// The workout's id in Apple Health, once Topset has written it there.
    public var healthWorkoutId: String?
    public var exercises: [SessionExerciseRecord]

    public init(
        id: SessionID,
        meta: RowMeta,
        name: String,
        status: Status,
        localDate: String,
        tz: String,
        startedAt: Date?,
        endedAt: Date?,
        note: String?,
        exercises: [SessionExerciseRecord]
    ) {
        self.id = id
        self.meta = meta
        self.name = name
        self.status = status
        self.localDate = localDate
        self.tz = tz
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.pausedS = 0
        self.source = .app
        self.note = note
        self.exercises = exercises
    }
}
