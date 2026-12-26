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
    /// A percent of the lifter's max for the lift, which holds until it steps
    /// up; `maxLb` is nil until their own sets give one.
    case percentOfE1RM(Double, maxLb: Double? = nil)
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

/// One exercise's plan inside a day: 3 × 6–8 @ 8 · 185 lb · 2:30.
public struct Prescription: Hashable, Sendable, Identifiable {
    /// How each set is done. Rest-pause and myo-reps add mini sets at the
    /// same weight after a short pause; a drop set adds lighter sets with no
    /// rest. A scheme this build doesn't know reads as straight.
    public enum Scheme: String, Codable, Hashable, Sendable, CaseIterable {
        case straight
        case topBackoff = "top_backoff"
        case restPause = "rest_pause"
        case myoReps = "myo_reps"
        case drop

        public init(from decoder: any Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Scheme(rawValue: raw) ?? .straight
        }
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
    /// Minis after each set; nil = the scheme's default (myo-reps: until one comes in under 3).
    public var miniSets: Int?
    /// Seconds between a set's parts; nil = the scheme's default.
    public var pauseSeconds: Int?
    /// How much lighter each drop is; nil = the default.
    public var dropPct: Int?
    /// nil = the Settings default for the exercise's mechanic.
    public var restSeconds: Int?
    /// nil = the gym's step for the loading type.
    public var stepLb: Double?
    /// Overrides the program's rule for this slot only.
    public var progression: PlanProgression?
    public var warmups: Warmups
    public var note: String?
    /// The weeks a program writes out for this lift; empty when every week runs as written.
    public var byWeek: [WeekDose]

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
        miniSets: Int? = nil,
        pauseSeconds: Int? = nil,
        dropPct: Int? = nil,
        stepLb: Double? = nil,
        progression: PlanProgression? = nil,
        warmups: Warmups = .auto,
        note: String? = nil,
        byWeek: [WeekDose] = []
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
        self.miniSets = miniSets
        self.pauseSeconds = pauseSeconds
        self.dropPct = dropPct
        self.restSeconds = restSeconds
        self.stepLb = stepLb
        self.progression = progression
        self.warmups = warmups
        self.note = note
        self.byWeek = byWeek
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
    /// Up to two muscles this block brings up, as the catalog names them: "side_delts".
    public var focus: [String]
    public var days: [ProgramDay]

    /// The program's first lift, which stands for it in pictures; nil before it has one.
    public var leadLift: String? { days.lazy.flatMap(\.prescriptions).first?.exerciseID }

    public init(
        name: String,
        goal: String,
        weeks: Int,
        startOn: String? = nil,
        deload: PlanDeload? = nil,
        ramp: Bool = false,
        schedule: PlanSchedule = .setDays,
        progression: PlanProgression = .double(),
        focus: [String] = [],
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
        self.focus = focus
        self.days = days
    }
}
