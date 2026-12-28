/// One phase of a program that has several: its own name, weeks and days. It
/// has no date, since it starts the day after the one before it ends.
/// `PhaseSpec` in packages/schema/src/program.ts.
public struct PlanPhase: Hashable, Sendable {
    /// "Heavier".
    public var name: String
    public var weeks: Int
    public var deload: PlanDeload?
    public var ramp: Bool
    public var schedule: PlanSchedule
    public var progression: PlanProgression
    public var focus: [String]
    public var days: [ProgramDay]

    /// The phase's first lift, which stands for it in pictures.
    public var leadLift: String? { days.lazy.flatMap(\.prescriptions).first?.exerciseID }

    public init(
        name: String, weeks: Int, deload: PlanDeload? = nil, ramp: Bool = false, schedule: PlanSchedule = .setDays,
        progression: PlanProgression = .double(), focus: [String] = [], days: [ProgramDay]
    ) {
        self.name = name
        self.weeks = weeks
        self.deload = deload
        self.ramp = ramp
        self.schedule = schedule
        self.progression = progression
        self.focus = focus
        self.days = days
    }
}

extension PlanPhase: Codable {
    enum CodingKeys: String, CodingKey {
        case name, weeks, deload, ramp, schedule, progression, focus, days
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        weeks = try container.decode(Int.self, forKey: .weeks)
        deload = try container.decodeIfPresent(PlanDeload.self, forKey: .deload)
        ramp = try container.decodeIfPresent(Bool.self, forKey: .ramp) ?? false
        schedule = try container.decodeIfPresent(PlanSchedule.self, forKey: .schedule) ?? .setDays
        progression = try container.decodeIfPresent(PlanProgression.self, forKey: .progression) ?? .double()
        focus = try container.decodeIfPresent([String].self, forKey: .focus) ?? []
        days = try container.decode([ProgramDay].self, forKey: .days)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(weeks, forKey: .weeks)
        try container.encode(deload, forKey: .deload)
        try container.encode(ramp, forKey: .ramp)
        try container.encode(schedule, forKey: .schedule)
        try container.encode(progression, forKey: .progression)
        if !focus.isEmpty { try container.encode(focus, forKey: .focus) }
        try container.encode(days, forKey: .days)
    }
}

extension ProgramSpec {
    /// Every phase in order, the first one included; empty for a program that runs one week of days throughout.
    public var phases: [PlanPhase] {
        guard !laterPhases.isEmpty else { return [] }
        let first = PlanPhase(
            name: phaseName ?? "Phase 1", weeks: weeks, deload: deload, ramp: ramp, schedule: schedule,
            progression: progression, focus: focus, days: days)
        return [first] + laterPhases
    }

    /// One phase as a program on its own, which is how it runs and how the phone keeps it.
    public func program(of phase: PlanPhase) -> ProgramSpec {
        ProgramSpec(
            name: name, goal: goal, weeks: phase.weeks, deload: phase.deload, ramp: phase.ramp,
            schedule: phase.schedule, progression: phase.progression, focus: phase.focus, days: phase.days)
    }
}
