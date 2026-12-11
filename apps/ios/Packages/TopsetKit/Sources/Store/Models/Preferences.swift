import Contracts
import Foundation
import SwiftData
import Training

/// How the app behaves for the lifter: rest timers, RPE, how weights go up,
/// notifications and appearance. One row per athlete, made with it, and
/// edited from onboarding and Settings. Mirrors `Settings` in
/// packages/schema/src/athlete.ts.
@Model
public final class Preferences {
    public enum RPEPrompt: String, Codable, Sendable, CaseIterable {
        case never
        /// After each working set. The default.
        case working
        /// After every set but warm-ups: drop and failure sets too.
        case every

        public var title: String {
            switch self {
            case .never: "Never"
            case .working: "Working sets"
            case .every: "Every set"
            }
        }
    }

    public enum Appearance: String, Codable, Sendable, CaseIterable {
        case system
        case light
        case dark

        public var title: String {
            switch self {
            case .system: "Automatic"
            case .light: "Light"
            case .dark: "Dark"
            }
        }
    }

    /// "stg_" and a ULID.
    @Attribute(.unique) public var id: String
    public var athlete: Athlete?

    /// Rest after a compound lift's set, then after an accessory's.
    public var restCompoundSeconds = 150
    public var restAccessorySeconds = 90
    /// Start the rest timer when a set is logged.
    public var restAutostart = true
    var rpePromptRaw = RPEPrompt.working.rawValue
    /// The rule copied into each new program and used for workouts outside one.
    var progressionRaw = PlanProgression.Kind.double.rawValue
    /// "Next weight up" per loading type.
    public var stepBarbellLb = 5.0
    public var stepDumbbellLb = 5.0
    public var stepMachineLb = 5.0
    public var stepCableLb = 5.0
    /// Show last time's sets under each exercise while logging.
    public var showLastTime = true
    /// Keep the screen on during a workout.
    public var keepAwake = true
    /// Dark by default, as Topset is designed; light or following iOS on request.
    var appearanceRaw = Appearance.dark.rawValue

    /// Notifications, each its own switch. Workout reminders stay off until a time is set.
    public var notifyRestDone = true
    public var notifyAIDrafts = true
    public var notifyReminder = false
    /// Minutes after midnight, local time: 1080 is 6:00 PM.
    public var reminderMinutes: Int?
    public var notifyStillRunning = true
    public var notifyNewBests = true
    public var notifyWeeklySummary = false
    /// Rest timer and Log set on the Lock Screen during a workout.
    public var liveActivity = true

    /// Whether Topset has shown its own primer and asked iOS, so it never nags.
    public var askedForHealth = false
    public var askedForNotifications = false

    public init() {
        id = SettingsID().rawValue
    }

    public var rpePrompt: RPEPrompt {
        get { RPEPrompt(rawValue: rpePromptRaw) ?? .working }
        set { rpePromptRaw = newValue.rawValue }
    }

    public var progression: PlanProgression.Kind {
        get { PlanProgression.Kind(rawValue: progressionRaw) ?? .double }
        set { progressionRaw = newValue.rawValue }
    }

    public var appearance: Appearance {
        get { Appearance(rawValue: appearanceRaw) ?? .dark }
        set { appearanceRaw = newValue.rawValue }
    }

    /// The steps as the progression math takes them.
    public var steps: LoadSteps {
        LoadSteps(barbell: stepBarbellLb, dumbbell: stepDumbbellLb, machine: stepMachineLb, cable: stepCableLb)
    }

    /// The rule the math runs for workouts outside a program.
    public var progressionRule: ProgressionRule {
        switch progression {
        case .double: .double()
        case .fixed: .fixed
        case .ai: .ai()
        }
    }

    /// The same rule as a program stores it.
    public var planProgression: PlanProgression {
        PlanProgression(kind: progression)
    }
}
