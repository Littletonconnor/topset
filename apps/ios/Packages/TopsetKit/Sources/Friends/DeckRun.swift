import Contracts
import Foundation

/// How far the lifter is through a deck and when they turned the first card.
/// Kept on the phone, so leaving the deck and coming back carries on.
struct DeckRun: Equatable {
    /// A day, as the server takes it.
    static let longest: TimeInterval = 86_400

    /// The card to do now, from 0.
    var index = 0
    var startedAt = Date.now

    func seconds(at now: Date) -> Int { min(max(1, Int(now.timeIntervalSince(startedAt) + 0.05)), Int(Self.longest)) }

    /// The one under way; nil for none, or one left so long ago that it no longer counts.
    static func read(_ challengeID: String, cards: Int, from defaults: UserDefaults = .standard, now: Date = .now)
        -> DeckRun?
    {
        guard let kept = defaults.array(forKey: key(challengeID)) as? [Double], kept.count == 2 else { return nil }
        let run = DeckRun(index: Int(kept[0]), startedAt: Date(timeIntervalSince1970: kept[1]))
        let age = now.timeIntervalSince(run.startedAt)
        return (0..<cards).contains(run.index) && (0..<longest).contains(age) ? run : nil
    }

    func keep(_ challengeID: String, in defaults: UserDefaults = .standard) {
        defaults.set([Double(index), startedAt.timeIntervalSince1970], forKey: Self.key(challengeID))
    }

    static func clear(_ challengeID: String, in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key(challengeID))
    }

    private static func key(_ challengeID: String) -> String { "deck-run-\(challengeID)" }
}
