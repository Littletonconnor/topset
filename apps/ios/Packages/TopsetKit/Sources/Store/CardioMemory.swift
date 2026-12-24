import Foundation
import Training

/// Remembers on the phone which kinds of cardio the lifter does, for the four
/// tiles at the top of the Cardio sheet and the two on the Train tab.
public struct CardioMemory {
    /// Where the choices are kept, for a screen that redraws when they change.
    public static let key = "cardio.choices"
    /// What the start sheet kept when it had only runs and walks.
    static let oldWalking = "run.walking"
    static let oldTreadmill = "run.treadmill"

    private let defaults: UserDefaults

    public init(_ defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The four kinds and the ones done. A lifter from before there were more
    /// than runs and walks keeps the last one they started.
    public var choices: CardioChoices {
        if let data = defaults.data(forKey: Self.key),
            let saved = Diagnostics.attempt({ try JSONDecoder().decode(CardioChoices.self, from: data) })
        {
            return saved
        }
        guard defaults.object(forKey: Self.oldWalking) != nil || defaults.object(forKey: Self.oldTreadmill) != nil
        else { return CardioChoices() }
        let treadmill = defaults.bool(forKey: Self.oldTreadmill)
        return defaults.bool(forKey: Self.oldWalking)
            ? CardioChoices(last: treadmill ? .treadmillWalk : .outdoorWalk)
            : CardioChoices(last: treadmill ? .treadmillRun : .outdoorRun)
    }

    /// Notes one started, or typed in.
    public func choose(_ kind: CardioActivity) {
        var choices = choices
        choices.choose(kind)
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(choices) }) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
