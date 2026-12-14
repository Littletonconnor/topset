/// The plan inside a program version, as packages/schema/src/program.ts
/// describes it: days in week order, each with its prescriptions in the order
/// they are done. Values only; the phone's database keeps them as JSON.

/// A day of the week, Monday first, as the schema spells it.
public enum Weekday: String, Codable, Hashable, Sendable, CaseIterable, Comparable {
    case mon, tue, wed, thu, fri, sat, sun

    /// 1 for Monday through 7 for Sunday.
    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }

    /// "Mon".
    public var short: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    /// "Monday".
    public var name: String {
        switch self {
        case .mon: "Monday"
        case .tue: "Tuesday"
        case .wed: "Wednesday"
        case .thu: "Thursday"
        case .fri: "Friday"
        case .sat: "Saturday"
        case .sun: "Sunday"
        }
    }

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool { lhs.number < rhs.number }
}

/// When the lifter trains: each day on its weekday, or the days in order on
/// any days of the week, done once the week's days are.
public enum PlanSchedule: String, Codable, Hashable, Sendable, CaseIterable {
    case setDays = "set_days"
    case anyDays = "any_days"
}

/// How weights go up: double progression (the default), fixed, or the AI adjusts.
public enum PlanProgression: Hashable, Sendable {
    public enum MissAction: String, Codable, Hashable, Sendable {
        case hold
        case drop5 = "drop_5"
        case drop10 = "drop_10"
    }

    public enum Fallback: String, Codable, Hashable, Sendable {
        case double
        case fixed
    }

    case double(missLimit: Int = 2, missAction: MissAction = .hold)
    case fixed
    case ai(fallback: Fallback = .double)

    /// The three choices in Settings and the builder, without their details.
    public enum Kind: String, Codable, Hashable, Sendable, CaseIterable {
        case double
        case fixed
        case ai
    }

    public var kind: Kind {
        switch self {
        case .double: .double
        case .fixed: .fixed
        case .ai: .ai
        }
    }

    /// The rule for a kind, with its defaults.
    public init(kind: Kind) {
        switch kind {
        case .double: self = .double()
        case .fixed: self = .fixed
        case .ai: self = .ai()
        }
    }
}

/// What a prescription's load aims at.
public enum LoadTarget: Hashable, Sendable {
    case load(lb: Double)
    case percentOfE1RM(Double)
    /// Pick a load that lands the prescribed RPE.
    case rpe
    case bodyweight(addedLb: Double?)
    /// A hold or timed piece: `seconds` to `maxSeconds` (nil = exactly
    /// `seconds`); `loadLb` for a weighted hold.
    case time(seconds: Int, maxSeconds: Int? = nil, loadLb: Double? = nil)
    /// A carry or cardio piece in metres: `meters` to `maxMeters`; `loadLb`
    /// for a carry; `seconds` as a goal time.
    case distance(meters: Double, maxMeters: Double? = nil, loadLb: Double? = nil, seconds: Int? = nil)
    /// An assisted lift: the help the machine gives. Less help is progress.
    case assisted(assistLb: Double)

    /// The pounds to start from, when the target names them: an assisted
    /// lift's help, like a logged assisted set's load.
    public var loadLb: Double? {
        switch self {
        case .load(let lb): lb
        case .bodyweight(let added): added
        case .time(_, _, let load), .distance(_, _, let load, _): load
        case .assisted(let help): help
        case .percentOfE1RM, .rpe: nil
        }
    }
}

/// A lighter week: fewer sets and less load in the listed weeks.
public struct PlanDeload: Codable, Hashable, Sendable {
    public var weeks: [Int]
    public var setsDelta: Int
    public var loadPct: Int

    public init(weeks: [Int], setsDelta: Int = -1, loadPct: Int = -10) {
        self.weeks = weeks
        self.setsDelta = setsDelta
        self.loadPct = loadPct
    }

    enum CodingKeys: String, CodingKey {
        case weeks
        case setsDelta = "sets_delta"
        case loadPct = "load_pct"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weeks = try container.decode([Int].self, forKey: .weeks)
        setsDelta = try container.decodeIfPresent(Int.self, forKey: .setsDelta) ?? -1
        loadPct = try container.decodeIfPresent(Int.self, forKey: .loadPct) ?? -10
    }
}

/// One exercise's plan inside a day: 3 × 6–8 @ 8 · 185 lb · 2:30.
public struct Prescription: Hashable, Sendable, Identifiable {
    public enum Scheme: String, Codable, Hashable, Sendable {
        case straight
        case topBackoff = "top_backoff"
    }

    public enum Warmups: String, Codable, Hashable, Sendable {
        case auto
        case none
        case custom
    }

    /// "push-a.2". Stable across versions: a swap keeps the slot.
    public var slotKey: String
    /// A catalog slug, or a custom exercise id.
    public var exerciseID: String
    /// "A" pairs A1 and A2 in order.
    public var superset: String?
    /// Working sets.
    public var sets: Int
    /// nil for timed work; min = max for fixed reps.
    public var reps: WireRange?
    public var amrapLast: Bool
    public var target: LoadTarget
    public var rpe: WireRange?
    public var scheme: Scheme
    public var backoffPct: Int?
    /// nil = the Settings default for the exercise's mechanic.
    public var restSeconds: Int?
    /// nil = the gym's step for the loading type.
    public var stepLb: Double?
    /// Overrides the program's rule for this slot only.
    public var progression: PlanProgression?
    public var warmups: Warmups
    public var note: String?

    public var id: String { slotKey }

    public init(
        slotKey: String,
        exerciseID: String,
        sets: Int,
        reps: WireRange?,
        target: LoadTarget,
        rpe: WireRange? = nil,
        restSeconds: Int? = nil,
        superset: String? = nil,
        amrapLast: Bool = false,
        scheme: Scheme = .straight,
        backoffPct: Int? = nil,
        stepLb: Double? = nil,
        progression: PlanProgression? = nil,
        warmups: Warmups = .auto,
        note: String? = nil
    ) {
        self.slotKey = slotKey
        self.exerciseID = exerciseID
        self.superset = superset
        self.sets = sets
        self.reps = reps
        self.amrapLast = amrapLast
        self.target = target
        self.rpe = rpe
        self.scheme = scheme
        self.backoffPct = backoffPct
        self.restSeconds = restSeconds
        self.stepLb = stepLb
        self.progression = progression
        self.warmups = warmups
        self.note = note
    }
}

/// "Push A" on Wednesday.
public struct ProgramDay: Hashable, Sendable, Identifiable {
    /// "push-a". Stable across versions.
    public var dayKey: String
    public var name: String
    /// nil = any day, done in order.
    public var weekday: Weekday?
    public var prescriptions: [Prescription]

    public var id: String { dayKey }

    public init(dayKey: String, name: String, weekday: Weekday?, prescriptions: [Prescription]) {
        self.dayKey = dayKey
        self.name = name
        self.weekday = weekday
        self.prescriptions = prescriptions
    }
}

/// What a person or an AI sends to create a program, and what a version holds
/// besides its bookkeeping: the whole plan.
public struct ProgramSpec: Hashable, Sendable {
    public var name: String
    /// "strength", "muscle" or "general".
    public var goal: String
    public var weeks: Int
    /// The first day of week 1, any day, "2026-12-13". nil = next Monday.
    public var startOn: String?
    public var deload: PlanDeload?
    /// RPE and sets climb through the block (Training's `BlockRamp`).
    public var ramp: Bool
    /// Set weekdays, or the days in order on any days. On any days no day has a weekday.
    public var schedule: PlanSchedule
    public var progression: PlanProgression
    public var days: [ProgramDay]

    public init(
        name: String,
        goal: String,
        weeks: Int,
        startOn: String? = nil,
        deload: PlanDeload? = nil,
        ramp: Bool = false,
        schedule: PlanSchedule = .setDays,
        progression: PlanProgression = .double(),
        days: [ProgramDay]
    ) {
        self.name = name
        self.goal = goal
        self.weeks = weeks
        self.startOn = startOn
        self.deload = deload
        self.ramp = ramp
        self.schedule = schedule
        self.progression = progression
        self.days = days
    }
}
