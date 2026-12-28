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

extension Prescription: Codable {
    enum CodingKeys: String, CodingKey {
        case slotKey = "slot_key"
        case exerciseID = "exercise_id"
        case superset, sets, reps, target, rpe, scheme, progression, warmups, note
        case amrapLast = "amrap_last"
        case backoffPct = "backoff_pct"
        case miniSets = "mini_sets"
        case pauseSeconds = "pause_s"
        case dropPct = "drop_pct"
        case restSeconds = "rest_s"
        case stepLb = "step_lb"
        case bySet = "by_set"
        case byWeek = "by_week"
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
        miniSets = try container.decodeIfPresent(Int.self, forKey: .miniSets)
        pauseSeconds = try container.decodeIfPresent(Int.self, forKey: .pauseSeconds)
        dropPct = try container.decodeIfPresent(Int.self, forKey: .dropPct)
        restSeconds = try container.decodeIfPresent(Int.self, forKey: .restSeconds)
        stepLb = try container.decodeIfPresent(Double.self, forKey: .stepLb)
        progression = try container.decodeIfPresent(PlanProgression.self, forKey: .progression)
        warmups = try container.decodeIfPresent(Warmups.self, forKey: .warmups) ?? .auto
        note = try container.decodeIfPresent(String.self, forKey: .note)
        bySet = try container.decodeIfPresent([SetDose].self, forKey: .bySet) ?? []
        byWeek = try container.decodeIfPresent([WeekDose].self, forKey: .byWeek) ?? []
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
        try container.encode(miniSets, forKey: .miniSets)
        try container.encode(pauseSeconds, forKey: .pauseSeconds)
        try container.encode(dropPct, forKey: .dropPct)
        try container.encode(restSeconds, forKey: .restSeconds)
        try container.encode(stepLb, forKey: .stepLb)
        try container.encode(progression, forKey: .progression)
        try container.encode(warmups, forKey: .warmups)
        try container.encode(note, forKey: .note)
        try container.encode(bySet.isEmpty ? nil : bySet, forKey: .bySet)
        try container.encode(byWeek.isEmpty ? nil : byWeek, forKey: .byWeek)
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
        case name, goal, weeks, deload, ramp, schedule, progression, focus, days
        case startOn = "start_on"
        case phaseName = "phase_name"
        case laterPhases = "later_phases"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        goal = try container.decode(String.self, forKey: .goal)
        weeks = try container.decode(Int.self, forKey: .weeks)
        startOn = try container.decodeIfPresent(String.self, forKey: .startOn)
        deload = try container.decodeIfPresent(PlanDeload.self, forKey: .deload)
        ramp = try container.decodeIfPresent(Bool.self, forKey: .ramp) ?? false
        schedule = try container.decodeIfPresent(PlanSchedule.self, forKey: .schedule) ?? .setDays
        progression = try container.decodeIfPresent(PlanProgression.self, forKey: .progression) ?? .double()
        focus = try container.decodeIfPresent([String].self, forKey: .focus) ?? []
        days = try container.decode([ProgramDay].self, forKey: .days)
        phaseName = try container.decodeIfPresent(String.self, forKey: .phaseName)
        laterPhases = try container.decodeIfPresent([PlanPhase].self, forKey: .laterPhases) ?? []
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
        try container.encode(schedule, forKey: .schedule)
        try container.encode(progression, forKey: .progression)
        // Optional with a default: left out when the block brings up no muscle.
        if !focus.isEmpty { try container.encode(focus, forKey: .focus) }
        try container.encode(days, forKey: .days)
        // Optional: left out by a program with one phase.
        try container.encodeIfPresent(phaseName, forKey: .phaseName)
        if !laterPhases.isEmpty { try container.encode(laterPhases, forKey: .laterPhases) }
    }
}
