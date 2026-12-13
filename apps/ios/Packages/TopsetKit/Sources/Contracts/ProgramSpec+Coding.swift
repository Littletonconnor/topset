import Foundation

// Coding for the plan types, split out so ProgramPlan.swift reads as a list of
// fields. Fields with a schema default may be left out when decoding; every
// nullable field is written as null, never left out.

extension PlanProgression: Codable {
    enum CodingKeys: String, CodingKey {
        case kind
        case missLimit = "miss_limit"
        case missAction = "miss_action"
        case fallback
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .kind) {
        case .double:
            self = .double(
                missLimit: try container.decodeIfPresent(Int.self, forKey: .missLimit) ?? 2,
                missAction: try container.decodeIfPresent(MissAction.self, forKey: .missAction) ?? .hold
            )
        case .fixed:
            self = .fixed
        case .ai:
            self = .ai(fallback: try container.decodeIfPresent(Fallback.self, forKey: .fallback) ?? .double)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind, forKey: .kind)
        switch self {
        case .double(let missLimit, let missAction):
            try container.encode(missLimit, forKey: .missLimit)
            try container.encode(missAction, forKey: .missAction)
        case .fixed:
            break
        case .ai(let fallback):
            try container.encode(fallback, forKey: .fallback)
        }
    }
}

extension LoadTarget: Codable {
    enum CodingKeys: String, CodingKey {
        case kind
        case loadLb = "load_lb"
        case pct
        case addedLb = "added_lb"
        case seconds
    }

    private enum Kind: String, Codable {
        case load
        case pctE1RM = "pct_e1rm"
        case rpe
        case bodyweight
        case time
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .kind) {
        case .load: self = .load(lb: try container.decode(Double.self, forKey: .loadLb))
        case .pctE1RM: self = .percentOfE1RM(try container.decode(Double.self, forKey: .pct))
        case .rpe: self = .rpe
        case .bodyweight: self = .bodyweight(addedLb: try container.decodeIfPresent(Double.self, forKey: .addedLb))
        case .time: self = .time(seconds: try container.decode(Int.self, forKey: .seconds))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .load(let lb):
            try container.encode(Kind.load, forKey: .kind)
            try container.encode(lb, forKey: .loadLb)
        case .percentOfE1RM(let pct):
            try container.encode(Kind.pctE1RM, forKey: .kind)
            try container.encode(pct, forKey: .pct)
        case .rpe:
            try container.encode(Kind.rpe, forKey: .kind)
        case .bodyweight(let added):
            try container.encode(Kind.bodyweight, forKey: .kind)
            try container.encode(added, forKey: .addedLb)
        case .time(let seconds):
            try container.encode(Kind.time, forKey: .kind)
            try container.encode(seconds, forKey: .seconds)
        }
    }
}

extension Prescription: Codable {
    enum CodingKeys: String, CodingKey {
        case slotKey = "slot_key"
        case exerciseID = "exercise_id"
        case superset, sets, reps, target, rpe, scheme, progression, warmups, note
        case amrapLast = "amrap_last"
        case backoffPct = "backoff_pct"
        case restSeconds = "rest_s"
        case stepLb = "step_lb"
    }

    /// A prescription as a spec sends it may have no slot key yet; the day
    /// assigns one, so it decodes as "" here.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        slotKey = try container.decodeIfPresent(String.self, forKey: .slotKey) ?? ""
        exerciseID = try container.decode(String.self, forKey: .exerciseID)
        superset = try container.decodeIfPresent(String.self, forKey: .superset)
        sets = try container.decode(Int.self, forKey: .sets)
        reps = try container.decodeIfPresent(WireRange.self, forKey: .reps)
        amrapLast = try container.decodeIfPresent(Bool.self, forKey: .amrapLast) ?? false
        target = try container.decode(LoadTarget.self, forKey: .target)
        rpe = try container.decodeIfPresent(WireRange.self, forKey: .rpe)
        scheme = try container.decodeIfPresent(Scheme.self, forKey: .scheme) ?? .straight
        backoffPct = try container.decodeIfPresent(Int.self, forKey: .backoffPct)
        restSeconds = try container.decodeIfPresent(Int.self, forKey: .restSeconds)
        stepLb = try container.decodeIfPresent(Double.self, forKey: .stepLb)
        progression = try container.decodeIfPresent(PlanProgression.self, forKey: .progression)
        warmups = try container.decodeIfPresent(Warmups.self, forKey: .warmups) ?? .auto
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(slotKey, forKey: .slotKey)
        try container.encode(exerciseID, forKey: .exerciseID)
        try container.encode(superset, forKey: .superset)
        try container.encode(sets, forKey: .sets)
        try container.encode(reps, forKey: .reps)
        try container.encode(amrapLast, forKey: .amrapLast)
        try container.encode(target, forKey: .target)
        try container.encode(rpe, forKey: .rpe)
        try container.encode(scheme, forKey: .scheme)
        try container.encode(backoffPct, forKey: .backoffPct)
        try container.encode(restSeconds, forKey: .restSeconds)
        try container.encode(stepLb, forKey: .stepLb)
        try container.encode(progression, forKey: .progression)
        try container.encode(warmups, forKey: .warmups)
        try container.encode(note, forKey: .note)
    }
}

extension ProgramDay: Codable {
    enum CodingKeys: String, CodingKey {
        case dayKey = "day_key"
        case name, weekday, prescriptions
    }

    /// A day as a spec sends it may have no key yet; it decodes as "".
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dayKey = try container.decodeIfPresent(String.self, forKey: .dayKey) ?? ""
        name = try container.decode(String.self, forKey: .name)
        weekday = try container.decodeIfPresent(Weekday.self, forKey: .weekday)
        prescriptions = try container.decode([Prescription].self, forKey: .prescriptions)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(dayKey, forKey: .dayKey)
        try container.encode(name, forKey: .name)
        try container.encode(weekday, forKey: .weekday)
        try container.encode(prescriptions, forKey: .prescriptions)
    }
}

extension ProgramSpec: Codable {
    enum CodingKeys: String, CodingKey {
        case name, goal, weeks, deload, ramp, progression, days
        case startOn = "start_on"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        goal = try container.decode(String.self, forKey: .goal)
        weeks = try container.decode(Int.self, forKey: .weeks)
        startOn = try container.decodeIfPresent(String.self, forKey: .startOn)
        deload = try container.decodeIfPresent(PlanDeload.self, forKey: .deload)
        ramp = try container.decodeIfPresent(Bool.self, forKey: .ramp) ?? false
        progression = try container.decodeIfPresent(PlanProgression.self, forKey: .progression) ?? .double()
        days = try container.decode([ProgramDay].self, forKey: .days)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(goal, forKey: .goal)
        try container.encode(weeks, forKey: .weeks)
        // start_on is optional in the schema, not nullable: leave it out when unset.
        try container.encodeIfPresent(startOn, forKey: .startOn)
        try container.encode(deload, forKey: .deload)
        try container.encode(ramp, forKey: .ramp)
        try container.encode(progression, forKey: .progression)
        try container.encode(days, forKey: .days)
    }
}
