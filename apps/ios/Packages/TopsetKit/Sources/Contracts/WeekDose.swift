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
    /// Every working set of the week, for a lift whose sets differ; it takes the place of sets, reps and pct.
    public var bySet: [SetDose]?

    public init(
        week: Int, sets: Int? = nil, reps: WireRange? = nil, rpe: WireRange? = nil, lastSet: LastSet? = nil,
        pct: Double? = nil, bySet: [SetDose]? = nil
    ) {
        self.week = week
        self.sets = sets
        self.reps = reps
        self.rpe = rpe
        self.lastSet = lastSet
        self.pct = pct
        self.bySet = bySet
    }

    /// Whether the week names nothing of its own.
    var isEmpty: Bool { hasSetsOfItsOwn == false && rpe == nil && lastSet == nil }

    /// Whether the week names its sets, reps or percent.
    var hasSetsOfItsOwn: Bool { bySet != nil || sets != nil || reps != nil || pct != nil }

    enum CodingKeys: String, CodingKey {
        case week, sets, reps, rpe, pct
        case amrapLast = "amrap_last"
        case bySet = "by_set"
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
        bySet = try container.decodeIfPresent([SetDose].self, forKey: .bySet)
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
        try container.encodeIfPresent(bySet, forKey: .bySet)
    }
}

extension Prescription {
    /// The prescription as the program writes it for a week. A week with sets, reps or
    /// a percent and no sets of their own does every set the same.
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
        if dose.hasSetsOfItsOwn { slot.bySet = dose.bySet ?? [] }
        return slot.ledByHeaviest()
    }

    /// The prescription after an edit to `old`: what the edit changed holds in every week,
    /// so the written weeks lose that field, and a week left with nothing of its own goes.
    public func settled(from old: Prescription) -> Prescription {
        guard !byWeek.isEmpty else { return self }
        let isEachSetNew = bySet != old.bySet
        var slot = self
        slot.byWeek = byWeek.compactMap { dose in
            var dose = dose
            if isEachSetNew || sets != old.sets { dose.sets = nil }
            if isEachSetNew || reps != old.reps { dose.reps = nil }
            if rpe != old.rpe { dose.rpe = nil }
            if amrapLast != old.amrapLast { dose.lastSet = nil }
            let pct = target.writtenPct
            if isEachSetNew || pct == nil || pct != old.target.writtenPct { dose.pct = nil }
            if setsMoved(from: old) { dose.bySet = nil }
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
