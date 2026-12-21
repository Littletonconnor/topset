import SwiftUI

/// Every haptic and sound in Topset, one case per moment. Loudness follows
/// rarity: a crisp tap for each set, Apple's success when a lift is done,
/// two firm taps and a chime when rest is over, and the full pattern only
/// for a new best and a finished workout, so those stand out. Touch, sound
/// and motion fire on the same frame. A moment not listed here is silent.
///
/// Screens play one with `.cue(_:trigger:)`, never `.sensoryFeedback`, so
/// every cue follows You › Sounds and haptics (SwiftLint `raw_haptics`).
/// The canvas's Design system page draws the map and each pattern.
public enum Cue: Sendable, Equatable {
    /// One crisp tap as the check fills.
    case setLogged
    /// The last set of a lift: a finished task.
    case liftDone
    /// A light tap at 3, 2 and 1 seconds left, and each second of a hold's lead-in.
    case restTick
    /// Two firm taps and the rest-over chime.
    case restOver
    /// Three rising taps with a soft tail, and the new-best chime.
    case newBest
    /// A later set beat today's best: the tag moves, with one light tap.
    case bestMoved
    /// A soft swell landing on one full tap, and the workout-done chime.
    case workoutDone
    /// A challenge won, as its result shows: the finished-workout swell and chime, the
    /// one other moment that earns them.
    case challengeWon
    /// Apple's patterns, by their documented meanings.
    case selection, success, warning, error
    /// A light tap, for a change Topset made on its own.
    case lightTap

    /// The system haptic, or nil for one of Topset's own patterns.
    var system: SensoryFeedback? {
        switch self {
        case .setLogged: .impact(flexibility: .rigid, intensity: 0.7)
        case .liftDone, .success: .success
        case .restTick, .bestMoved, .lightTap: .impact(weight: .light)
        case .selection: .selection
        case .warning: .warning
        case .error: .error
        case .restOver, .newBest, .workoutDone, .challengeWon: nil
        }
    }

    /// Topset's own pattern, for the three moments that earn one.
    var pattern: CuePattern? {
        switch self {
        case .restOver: .restOver
        case .newBest: .newBest
        case .workoutDone, .challengeWon: .workoutDone
        default: nil
        }
    }

    /// The sound that plays with it, if any.
    public var chime: Chime? {
        switch self {
        case .restOver: .restOver
        case .newBest: .newBest
        case .workoutDone, .challengeWon: .workoutDone
        default: nil
        }
    }

    /// Kept with haptics on Minimal: the moments a lifter waits for, and failures.
    var isKey: Bool {
        switch self {
        case .restOver, .newBest, .workoutDone, .challengeWon, .error: true
        default: false
        }
    }
}

extension Chime {
    /// The moment this sound belongs to, whose haptic plays with it.
    public var cue: Cue {
        switch self {
        case .restOver: .restOver
        case .newBest: .newBest
        case .workoutDone: .workoutDone
        }
    }
}

/// You › Sounds and haptics, as every cue reads it.
public struct CueSettings: Hashable, Sendable {
    public enum Haptics: String, Hashable, Sendable, CaseIterable {
        /// Every set, timers, bests and the rest.
        case full
        /// Rest over, new bests, workout done and errors.
        case minimal
        case off
    }

    public var haptics: Haptics
    public var sounds: Bool

    public init(haptics: Haptics, sounds: Bool) {
        self.haptics = haptics
        self.sounds = sounds
    }

    public static let standard = CueSettings(haptics: .full, sounds: true)

    /// Whether the cue's haptic plays.
    public func feels(_ cue: Cue) -> Bool {
        switch haptics {
        case .full: true
        case .minimal: cue.isKey
        case .off: false
        }
    }

    /// The cue's sound, when sounds are on.
    public func sound(for cue: Cue) -> Chime? {
        sounds ? cue.chime : nil
    }
}

extension EnvironmentValues {
    /// Set once at the app's root from the lifter's preferences.
    @Entry public var cueSettings: CueSettings = .standard
}

extension View {
    /// Plays `cue` each time `trigger` changes.
    public func cue(_ cue: Cue, trigger: some Equatable) -> some View {
        modifier(CueModifier(trigger: trigger) { _, _ in cue })
    }

    /// Plays the cue `pick` returns each time `trigger` changes, or nothing for nil.
    public func cue<Trigger: Equatable>(trigger: Trigger, _ pick: @escaping (Trigger, Trigger) -> Cue?) -> some View {
        modifier(CueModifier(trigger: trigger, pick: pick))
    }

    /// Plays `cue` once, when the view first appears: a finished workout's summary.
    public func cueOnAppear(_ cue: Cue) -> some View {
        modifier(CueOnAppear(cue: cue))
    }
}

private struct CueModifier<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let pick: (Trigger, Trigger) -> Cue?
    @Environment(\.cueSettings) private var settings

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(trigger: trigger) { old, new in
                pick(old, new).flatMap { settings.feels($0) ? $0.system : nil }
            }
            .onChange(of: trigger) { old, new in
                guard let cue = pick(old, new) else { return }
                CuePlayer.shared.playOwn(cue, settings: settings)
            }
    }
}

private struct CueOnAppear: ViewModifier {
    let cue: Cue
    @Environment(\.cueSettings) private var settings
    @State private var played = false

    func body(content: Content) -> some View {
        content.onAppear {
            guard !played else { return }
            played = true
            CuePlayer.shared.play(cue, settings: settings)
        }
    }
}
