import Foundation

// Coding for SessionRecord, split out so the type itself reads as a list of fields.

enum MetaKeys: String, CodingKey {
    case athleteId = "athlete_id"
    case createdAt = "created_at"
    case createdBy = "created_by"
    case updatedAt = "updated_at"
    case updatedBy = "updated_by"
    case rev
    case deletedAt = "deleted_at"
}

extension RowMeta {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: MetaKeys.self)
        athleteId = try container.decode(AthleteID.self, forKey: .athleteId)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        createdBy = try container.decode(Actor.self, forKey: .createdBy)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        updatedBy = try container.decode(Actor.self, forKey: .updatedBy)
        rev = try container.decode(Int.self, forKey: .rev)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: MetaKeys.self)
        try container.encode(athleteId, forKey: .athleteId)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(createdBy, forKey: .createdBy)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(updatedBy, forKey: .updatedBy)
        try container.encode(rev, forKey: .rev)
        try container.encode(deletedAt, forKey: .deletedAt)
    }
}

extension SessionRecord {
    enum CodingKeys: String, CodingKey {
        case id, name, week, status, tz, source, note, exercises
        case programId = "program_id"
        case versionId = "version_id"
        case dayKey = "day_key"
        case localDate = "local_date"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case pausedS = "paused_s"
        case adjustmentId = "adjustment_id"
        case readiness
        case bodyweightLb = "bodyweight_lb"
        case healthWorkoutId = "health_workout_id"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(SessionID.self, forKey: .id)
        meta = try RowMeta(from: decoder)
        name = try container.decode(String.self, forKey: .name)
        programId = try container.decodeIfPresent(String.self, forKey: .programId)
        versionId = try container.decodeIfPresent(String.self, forKey: .versionId)
        dayKey = try container.decodeIfPresent(String.self, forKey: .dayKey)
        week = try container.decodeIfPresent(Int.self, forKey: .week)
        status = try container.decode(Status.self, forKey: .status)
        localDate = try container.decode(String.self, forKey: .localDate)
        tz = try container.decode(String.self, forKey: .tz)
        startedAt = try container.decodeIfPresent(Date.self, forKey: .startedAt)
        endedAt = try container.decodeIfPresent(Date.self, forKey: .endedAt)
        pausedS = try container.decodeIfPresent(Int.self, forKey: .pausedS) ?? 0
        source = try container.decode(Source.self, forKey: .source)
        bodyweightLb = try container.decodeIfPresent(Double.self, forKey: .bodyweightLb)
        note = try container.decodeIfPresent(String.self, forKey: .note)
        healthWorkoutId = try container.decodeIfPresent(String.self, forKey: .healthWorkoutId)
        exercises = try container.decode([SessionExerciseRecord].self, forKey: .exercises)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try meta.encode(to: encoder)
        try container.encode(name, forKey: .name)
        try container.encode(programId, forKey: .programId)
        try container.encode(versionId, forKey: .versionId)
        try container.encode(dayKey, forKey: .dayKey)
        try container.encode(week, forKey: .week)
        try container.encode(status, forKey: .status)
        try container.encode(localDate, forKey: .localDate)
        try container.encode(tz, forKey: .tz)
        try container.encode(startedAt, forKey: .startedAt)
        try container.encode(endedAt, forKey: .endedAt)
        try container.encode(pausedS, forKey: .pausedS)
        try container.encode(source, forKey: .source)
        try container.encodeNil(forKey: .adjustmentId)
        try container.encodeNil(forKey: .readiness)
        try container.encode(bodyweightLb, forKey: .bodyweightLb)
        try container.encode(note, forKey: .note)
        try container.encode(healthWorkoutId, forKey: .healthWorkoutId)
        try container.encode(exercises, forKey: .exercises)
    }
}
