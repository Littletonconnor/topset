/// A lift's own numbers in one week of its program, as WeekDose in
/// packages/schema/src/weekDose.ts. A field left out runs as the prescription writes it.
public struct WeekDose: Hashable, Sendable, Codable {
    /// What a week does to the last set: as many reps as possible, or like the rest.
    public typealias LastSet = PrescriptionPatch.LastSet

    public var week: Int
    public var sets: Int?
    public var reps: WireRange?
    public var rpe: WireRange?
    public var lastSet: LastSet?
    /// Percent of the lifter's max, for a target written as one.
    public var pct: Double?

    public init(
        week: Int, sets: Int? = nil, reps: WireRange? = nil, rpe: WireRange? = nil, lastSet: LastSet? = nil,
        pct: Double? = nil
    ) {
        self.week = week
        self.sets = sets
        self.reps = reps
        self.rpe = rpe
        self.lastSet = lastSet
        self.pct = pct
    }

    /// Whether the week names nothing of its own.
    var isEmpty: Bool { sets == nil && reps == nil && rpe == nil && lastSet == nil && pct == nil }

    enum CodingKeys: String, CodingKey {
        case week, sets, reps, rpe, pct
        case amrapLast = "amrap_last"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        week = try container.decode(Int.self, forKey: .week)
        sets = try container.decodeIfPresent(Int.self, forKey: .sets)
        reps = try container.decodeIfPresent(WireRange.self, forKey: .reps)
        rpe = try container.decodeIfPresent(WireRange.self, forKey: .rpe)
        lastSet = try container.decodeIfPresent(Bool.self, forKey: .amrapLast).map {
            $0 ? .asManyAsPossible : .prescribed
        }
        pct = try container.decodeIfPresent(Double.self, forKey: .pct)
    }

    /// Fields the week doesn't name are left out: the schema takes no nulls here.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(week, forKey: .week)
        try container.encodeIfPresent(sets, forKey: .sets)
        try container.encodeIfPresent(reps, forKey: .reps)
        try container.encodeIfPresent(rpe, forKey: .rpe)
        try container.encodeIfPresent(lastSet.map { $0 == .asManyAsPossible }, forKey: .amrapLast)
        try container.encodeIfPresent(pct, forKey: .pct)
    }
}

extension Prescription {
    /// The prescription as the program writes it for a week.
    public func inWeek(_ week: Int) -> Prescription {
        guard let dose = byWeek.first(where: { $0.week == week }) else { return self }
        var slot = self
        slot.sets = dose.sets ?? sets
        slot.reps = dose.reps ?? reps
        slot.rpe = dose.rpe ?? rpe
        slot.amrapLast = dose.lastSet.map { $0 == .asManyAsPossible } ?? amrapLast
        if let pct = dose.pct, case .percentOfE1RM(_, let max) = target {
            slot.target = .percentOfE1RM(pct, maxLb: max)
        }
        return slot
    }

    /// The prescription after an edit to `old`: what the edit changed holds in every week,
    /// so the written weeks lose that field, and a week left with nothing of its own goes.
    public func settled(from old: Prescription) -> Prescription {
        guard !byWeek.isEmpty else { return self }
        var slot = self
        slot.byWeek = byWeek.compactMap { dose in
            var dose = dose
            if sets != old.sets { dose.sets = nil }
            if reps != old.reps { dose.reps = nil }
            if rpe != old.rpe { dose.rpe = nil }
            if amrapLast != old.amrapLast { dose.lastSet = nil }
            if target.writtenPct == nil || target.writtenPct != old.target.writtenPct { dose.pct = nil }
            return dose.isEmpty ? nil : dose
        }
        return slot
    }
}

extension LoadTarget {
    fileprivate var writtenPct: Double? {
        if case .percentOfE1RM(let pct, _) = self { return pct }
        return nil
    }
}
