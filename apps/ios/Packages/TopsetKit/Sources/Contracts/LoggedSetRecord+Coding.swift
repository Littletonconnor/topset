import Foundation

extension LoggedSetRecord {
    enum CodingKeys: String, CodingKey {
        case id, position, type, amrap, reps, side, rpe, planned
        case loadLb = "load_lb"
        case loadInDoubt = "load_in_doubt"
        case durationS = "duration_s"
        case distanceM = "distance_m"
        case completedAt = "completed_at"
        case loggedVia = "logged_via"
        case editCount = "edit_count"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(SetID.self, forKey: .id)
        meta = try RowMeta(from: decoder)
        position = try container.decode(Int.self, forKey: .position)
        type = try container.decodeIfPresent(SetType.self, forKey: .type) ?? .working
        loadLb = try container.decodeIfPresent(Double.self, forKey: .loadLb)
        loadInDoubt = try container.decodeIfPresent(Bool.self, forKey: .loadInDoubt) ?? false
        reps = try container.decodeIfPresent(Int.self, forKey: .reps)
        durationS = try container.decodeIfPresent(Double.self, forKey: .durationS)
        distanceM = try container.decodeIfPresent(Double.self, forKey: .distanceM)
        rpe = try container.decodeIfPresent(Double.self, forKey: .rpe)
        completedAt = try container.decode(Date.self, forKey: .completedAt)
        loggedVia = try container.decode(LoggedVia.self, forKey: .loggedVia)
        planned = try container.decodeIfPresent(Planned.self, forKey: .planned)
        editCount = try container.decodeIfPresent(Int.self, forKey: .editCount) ?? 0
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try meta.encode(to: encoder)
        try container.encode(position, forKey: .position)
        try container.encode(type, forKey: .type)
        try container.encode(false, forKey: .amrap)
        try container.encode(loadLb, forKey: .loadLb)
        try container.encode(loadInDoubt, forKey: .loadInDoubt)
        try container.encode(reps, forKey: .reps)
        try container.encodeNil(forKey: .side)
        try container.encode(durationS, forKey: .durationS)
        try container.encode(distanceM, forKey: .distanceM)
        try container.encode(rpe, forKey: .rpe)
        try container.encode(completedAt, forKey: .completedAt)
        try container.encode(loggedVia, forKey: .loggedVia)
        try container.encode(planned, forKey: .planned)
        try container.encode(editCount, forKey: .editCount)
    }
}
