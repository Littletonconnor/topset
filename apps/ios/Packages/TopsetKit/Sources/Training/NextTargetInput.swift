// Progression inputs and results, ported from packages/training/src/progression/types.ts.

/// How a slot's weight changes between sessions (ProgressionRule in program.ts).
public enum ProgressionRule: Hashable, Sendable {
    /// Hit the top of the rep range on every set, then add load.
    case double(missLimit: Int = 2, missAction: MissAction = .hold)
    /// The same load every time.
    case fixed
    /// The connected AI adjusts; falls back to a built-in rule when it goes quiet.
    case ai(fallback: Fallback = .double)

    public enum MissAction: String, Codable, Sendable {
        case hold
        case drop5 = "drop_5"
        case drop10 = "drop_10"
    }

    public enum Fallback: String, Codable, Sendable {
        case double
        case fixed
    }

    /// The rule's name as NextTarget records it.
    public var kind: NextTargetResult.RuleApplied {
        switch self {
        case .double: .double
        case .fixed: .fixed
        case .ai: .ai
        }
    }
}

/// What a prescription aims for (Target in program.ts).
public enum Target: Hashable, Sendable {
    case load(lb: Double)
    /// A percent of the lifter's max: `maxLb` once one is set, else of the rolling e1RM.
    case percentOfE1RM(Double, maxLb: Double? = nil)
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
}

public enum Scheme: String, Codable, Sendable {
    case straight
    /// One top set, then lighter back-off sets. Only the top set is judged.
    case topBackoff = "top_backoff"
}

public struct PrescriptionInput: Hashable, Sendable {
    public var sets: Int
    public var reps: Bounds?
    public var rpe: Bounds?
    public var target: Target
    public var scheme: Scheme
    public var stepLb: Double?

    public init(
        sets: Int,
        reps: Bounds?,
        rpe: Bounds?,
        target: Target,
        scheme: Scheme = .straight,
        stepLb: Double? = nil
    ) {
        self.sets = sets
        self.reps = reps
        self.rpe = rpe
        self.target = target
        self.scheme = scheme
        self.stepLb = stepLb
    }
}

public struct Deload: Codable, Hashable, Sendable {
    public var setsDelta: Int
    public var loadPct: Double

    public init(setsDelta: Int, loadPct: Double) {
        self.setsDelta = setsDelta
        self.loadPct = loadPct
    }
}

/// One past session of a slot: its logged sets. Histories are most recent first.
public struct Exposure: Codable, Hashable, Sendable {
    public var localDate: String
    public var sets: [SetInput]
    /// A session in a deload week is ignored for progression. Absent in JSON
    /// means not a deload.
    public var deload: Bool

    public init(localDate: String, sets: [SetInput], deload: Bool = false) {
        self.localDate = localDate
        self.sets = sets
        self.deload = deload
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        localDate = try container.decode(String.self, forKey: .localDate)
        sets = try container.decode([SetInput].self, forKey: .sets)
        deload = try container.decodeIfPresent(Bool.self, forKey: .deload) ?? false
    }
}

public struct NextTargetInput: Hashable, Sendable {
    public var rule: ProgressionRule
    public var prescription: PrescriptionInput
    public var loadingType: LoadingType
    public var tracking: Tracking
    /// Most recent first. `history[0]` is normally the session that just finished.
    public var history: [Exposure]
    /// The load the slot was set to before this session, if any.
    public var currentLoadLb: Double?
    /// Best recent e1RM, for percent and RPE targets and first times.
    public var e1rmLb: Double?
    public var gym: GymInput
    public var steps: LoadSteps
    /// The deload when the coming week is a deload week.
    public var deloadNext: Deload?
    /// For `.ai`: days since that AI's last load proposal; nil if never.
    public var aiQuietDays: Int?
    /// For `.ai`: the connection's name in messages ("Claude").
    public var aiName: String?
    /// How sure Topset is of this lift's strength; a lift still settling may
    /// rise 10% a session, not 5%.
    public var calibrationState: CalibrationState
    /// Beginner linear progression (a new lifter's barbell compound, see
    /// `linearFor`): every set at the bottom of the range or better, at or
    /// under the RPE target, earns the step.
    public var linear: Bool
    /// Catalog `distance_unit`, for the words of a distance target.
    public var distanceUnit: DistanceUnit?
    /// Whole reps the lifter's ratings run easy (+) or hard (−), from
    /// `RatingOffset.applied`; ratings are read through it.
    public var ratingOffset: Double
    /// This lift's pace in percent of e1RM a week from its own log (`Pace`
    /// with source `.log`); nil while it rests on the prior. A lift climbing
    /// fast enough to cover two load steps between sessions takes both.
    public var pacePctPerWeek: Double?

    public init(
        rule: ProgressionRule,
        prescription: PrescriptionInput,
        loadingType: LoadingType,
        tracking: Tracking,
        history: [Exposure],
        currentLoadLb: Double? = nil,
        e1rmLb: Double? = nil,
        gym: GymInput = .standard,
        steps: LoadSteps = .standard,
        deloadNext: Deload? = nil,
        aiQuietDays: Int? = nil,
        aiName: String? = nil,
        calibrationState: CalibrationState = .calibrated,
        linear: Bool = false,
        distanceUnit: DistanceUnit? = nil,
        ratingOffset: Double = 0,
        pacePctPerWeek: Double? = nil
    ) {
        self.rule = rule
        self.prescription = prescription
        self.loadingType = loadingType
        self.tracking = tracking
        self.history = history
        self.currentLoadLb = currentLoadLb
        self.e1rmLb = e1rmLb
        self.gym = gym
        self.steps = steps
        self.deloadNext = deloadNext
        self.aiQuietDays = aiQuietDays
        self.aiName = aiName
        self.calibrationState = calibrationState
        self.linear = linear
        self.distanceUnit = distanceUnit
        self.ratingOffset = ratingOffset
        self.pacePctPerWeek = pacePctPerWeek
    }

    var isAssisted: Bool { tracking == .assistedReps }
}

/// The NextTarget row, minus ids.
public struct NextTargetResult: Codable, Hashable, Sendable {
    public enum Decision: String, Codable, Sendable {
        case addLoad = "add_load"
        case addReps = "add_reps"
        case addTime = "add_time"
        case addDistance = "add_distance"
        case hold
        case drop
        case deload
        case firstTime = "first_time"
    }

    public enum RuleApplied: String, Codable, Sendable {
        case double
        case fixed
        case ai
    }

    public var loadLb: Double?
    public var reps: Bounds?
    /// The first sets when they take the next load before the others; `loadLb` is then the others'.
    public var firstSets: FirstSets?
    /// The set that goes for one more rep than last time, from 0, when reps grow one set at a time.
    public var oneMore: Int?
    /// Seconds per set, for types with time. Nil for rep-based types.
    public var seconds: Bounds?
    /// Metres per set, for types with distance. Nil for rep-based types.
    public var distanceM: Bounds?
    /// Sets to add or remove next time (deload weeks only).
    public var setsDelta: Int
    public var decision: Decision
    /// House voice, at most 80 characters: "Hit 8, 8, 8. Adding 5 lb."
    public var because: String
    /// Which rule produced it; an AI rule reports its fallback once it runs.
    public var ruleApplied: RuleApplied

    public init(
        loadLb: Double?,
        reps: Bounds?,
        seconds: Bounds? = nil,
        distanceM: Bounds? = nil,
        setsDelta: Int = 0,
        decision: Decision,
        because: String,
        ruleApplied: RuleApplied,
        firstSets: FirstSets? = nil,
        oneMore: Int? = nil
    ) {
        self.loadLb = loadLb
        self.reps = reps
        self.seconds = seconds
        self.distanceM = distanceM
        self.setsDelta = setsDelta
        self.decision = decision
        self.because = because
        self.ruleApplied = ruleApplied
        self.firstSets = firstSets
        self.oneMore = oneMore
    }
}

/// The AI rule falls back after this many days without a proposal.
public let aiFallbackDays = 10

/// Keeps `because` within the 80-character limit on NextTarget.
func clip(_ text: String, max: Int = 80) -> String {
    guard text.count > max else { return text }
    let head = text.prefix(max - 1)
    return String(head.reversed().drop { $0 == " " }.reversed()) + "…"
}

/// "8, 8, 7": the reps hit, as the voice writes them.
func repList(_ reps: [Int]) -> String {
    reps.map(String.init).joined(separator: ", ")
}
