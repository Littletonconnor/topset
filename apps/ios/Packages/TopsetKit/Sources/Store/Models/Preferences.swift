import Contracts
import Foundation
import SwiftData
import Training

/// How the app behaves for the lifter: rest timers, RPE, how weights go up,
/// notifications and appearance. One row per athlete, made with it, and
/// edited from onboarding and Settings, and sent whole to PUT /v1/settings.
/// Stored fields are generated from `SettingsSpec` in packages/schema/src/athlete.ts.
extension Preferences {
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

    /// How much the phone taps back: every log, only timers and bests, or never.
    public enum Haptics: String, Codable, Sendable, CaseIterable {
        case full
        case minimal
        case off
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

    /// A new row under "stg_" and a ULID.
    public convenience init() {
        self.init(id: SettingsID().rawValue)
    }

    /// New preferences in `units`, with that unit's usual weight steps.
    public convenience init(units: WeightUnit) {
        self.init()
        self.units = units
        let steps = units.standardSteps
        stepBarbellLb = steps.barbell
        stepDumbbellLb = steps.dumbbell
        stepMachineLb = steps.machine
        stepCableLb = steps.cable
    }

    public var haptics: Haptics {
        get { Haptics(rawValue: hapticsRaw) ?? .full }
        set { hapticsRaw = newValue.rawValue }
    }

    public var rpePrompt: RPEPrompt {
        get { RPEPrompt(rawValue: rpePromptRaw) ?? .working }
        set { rpePromptRaw = newValue.rawValue }
    }

    public var progression: PlanProgression.Kind {
        get { PlanProgression.Kind(rawValue: progressionRaw) ?? .double }
        set { progressionRaw = newValue.rawValue }
    }

    /// The unit loads read and are typed in. Storage stays pounds.
    public var units: WeightUnit {
        get { WeightUnit(rawValue: unitsRaw) ?? .pounds }
        set { unitsRaw = newValue.rawValue }
    }

    public var appearance: Appearance {
        get { Appearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    /// The steps as the progression math takes them.
    public var steps: LoadSteps {
        LoadSteps(barbell: stepBarbellLb, dumbbell: stepDumbbellLb, machine: stepMachineLb, cable: stepCableLb)
    }

    /// How long the rest timer runs after a lift with no rest of its own.
    public var rest: RestSetting {
        RestSetting(compound: restCompoundSeconds, accessory: restAccessorySeconds)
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
