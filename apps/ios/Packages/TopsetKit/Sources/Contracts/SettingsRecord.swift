import Foundation

/// The lifter's settings as PUT and GET /v1/settings carry them: `SettingsSpec`
/// in packages/schema/src/athlete.ts. The progression rule travels as its kind
/// alone; the server fills the rule's other fields with the contract's defaults.
public struct SettingsRecord: Codable, Hashable, Sendable {
    /// "Next weight up" per loading type, in pounds.
    public struct Steps: Codable, Hashable, Sendable {
        public var barbell: Double
        public var dumbbell: Double
        public var machine: Double
        public var cable: Double

        public init(barbell: Double, dumbbell: Double, machine: Double, cable: Double) {
            self.barbell = barbell
            self.dumbbell = dumbbell
            self.machine = machine
            self.cable = cable
        }
    }

    public struct Notify: Codable, Hashable, Sendable {
        public var restDone: Bool
        public var aiDrafts: Bool
        public var reminder: Bool
        /// "07:30", or nil for none.
        public var reminderTime: String?
        public var stillRunning: Bool
        public var newBests: Bool
        public var weeklySummary: Bool

        public init(
            restDone: Bool, aiDrafts: Bool, reminder: Bool, reminderTime: String?, stillRunning: Bool,
            newBests: Bool, weeklySummary: Bool
        ) {
            self.restDone = restDone
            self.aiDrafts = aiDrafts
            self.reminder = reminder
            self.reminderTime = reminderTime
            self.stillRunning = stillRunning
            self.newBests = newBests
            self.weeklySummary = weeklySummary
        }

        enum CodingKeys: String, CodingKey {
            case reminder
            case restDone = "rest_done"
            case aiDrafts = "ai_drafts"
            case reminderTime = "reminder_time"
            case stillRunning = "still_running"
            case newBests = "new_bests"
            case weeklySummary = "weekly_summary"
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(restDone, forKey: .restDone)
            try container.encode(aiDrafts, forKey: .aiDrafts)
            try container.encode(reminder, forKey: .reminder)
            try container.encode(reminderTime, forKey: .reminderTime)
            try container.encode(stillRunning, forKey: .stillRunning)
            try container.encode(newBests, forKey: .newBests)
            try container.encode(weeklySummary, forKey: .weeklySummary)
        }
    }

    /// `{ "kind": "double" }`: the rule's other fields take their defaults.
    struct Progression: Codable, Hashable, Sendable {
        var kind: String
    }

    public var id: SettingsID
    public var restCompoundS: Int
    public var restAccessoryS: Int
    public var restAutostart: Bool
    public var rpePrompt: String
    /// "double", "fixed" or "ai".
    public var progressionKind: String
    public var steps: Steps
    public var suggestWarmups: Bool
    public var showLastTime: Bool
    public var keepAwake: Bool
    public var appearance: String
    public var haptics: String
    /// The rest-over, new-best and workout-done sounds.
    public var sounds: Bool
    public var notify: Notify
    public var liveActivity: Bool
    /// "lb" or "kg": how loads read and are typed. Storage stays pounds.
    public var units: String

    public init(
        id: SettingsID, restCompoundS: Int, restAccessoryS: Int, restAutostart: Bool, rpePrompt: String,
        progressionKind: String, steps: Steps, suggestWarmups: Bool, showLastTime: Bool, keepAwake: Bool,
        appearance: String, haptics: String, sounds: Bool = true, notify: Notify, liveActivity: Bool,
        units: String = "lb"
    ) {
        self.id = id
        self.restCompoundS = restCompoundS
        self.restAccessoryS = restAccessoryS
        self.restAutostart = restAutostart
        self.rpePrompt = rpePrompt
        self.progressionKind = progressionKind
        self.steps = steps
        self.suggestWarmups = suggestWarmups
        self.showLastTime = showLastTime
        self.keepAwake = keepAwake
        self.appearance = appearance
        self.haptics = haptics
        self.sounds = sounds
        self.notify = notify
        self.liveActivity = liveActivity
        self.units = units
    }

    enum CodingKeys: String, CodingKey {
        case id, appearance, haptics, sounds, notify, units
        case restCompoundS = "rest_compound_s"
        case restAccessoryS = "rest_accessory_s"
        case restAutostart = "rest_autostart"
        case rpePrompt = "rpe_prompt"
        case progression = "default_progression"
        case steps = "steps_lb"
        case suggestWarmups = "suggest_warmups"
        case showLastTime = "show_last_time"
        case keepAwake = "keep_awake"
        case liveActivity = "live_activity"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(SettingsID.self, forKey: .id)
        restCompoundS = try container.decode(Int.self, forKey: .restCompoundS)
        restAccessoryS = try container.decode(Int.self, forKey: .restAccessoryS)
        restAutostart = try container.decode(Bool.self, forKey: .restAutostart)
        rpePrompt = try container.decode(String.self, forKey: .rpePrompt)
        progressionKind = try container.decode(Progression.self, forKey: .progression).kind
        steps = try container.decode(Steps.self, forKey: .steps)
        suggestWarmups = try container.decode(Bool.self, forKey: .suggestWarmups)
        showLastTime = try container.decode(Bool.self, forKey: .showLastTime)
        keepAwake = try container.decode(Bool.self, forKey: .keepAwake)
        appearance = try container.decode(String.self, forKey: .appearance)
        haptics = try container.decode(String.self, forKey: .haptics)
        sounds = try container.decodeIfPresent(Bool.self, forKey: .sounds) ?? true
        notify = try container.decode(Notify.self, forKey: .notify)
        liveActivity = try container.decode(Bool.self, forKey: .liveActivity)
        units = try container.decodeIfPresent(String.self, forKey: .units) ?? "lb"
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(restCompoundS, forKey: .restCompoundS)
        try container.encode(restAccessoryS, forKey: .restAccessoryS)
        try container.encode(restAutostart, forKey: .restAutostart)
        try container.encode(rpePrompt, forKey: .rpePrompt)
        try container.encode(Progression(kind: progressionKind), forKey: .progression)
        try container.encode(steps, forKey: .steps)
        try container.encode(suggestWarmups, forKey: .suggestWarmups)
        try container.encode(showLastTime, forKey: .showLastTime)
        try container.encode(keepAwake, forKey: .keepAwake)
        try container.encode(appearance, forKey: .appearance)
        try container.encode(haptics, forKey: .haptics)
        try container.encode(sounds, forKey: .sounds)
        try container.encode(notify, forKey: .notify)
        try container.encode(liveActivity, forKey: .liveActivity)
        try container.encode(units, forKey: .units)
    }
}
