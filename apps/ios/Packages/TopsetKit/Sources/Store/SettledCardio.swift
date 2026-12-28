import Foundation

/// Stretches of time whose recordings in Apple Health stay out: cardio the
/// lifter deleted, which would come back on the next read, and cardio inside a
/// longer workout, which already counts it. Kept with their account.
public enum SettledCardio {
    static let key = "health.runs.settled"
    /// Longer than Health is read back.
    static let days = 45.0
    /// This much of a recording inside a settled stretch is the same outing.
    static let share = 0.5

    public static func add(_ start: Date, seconds: Double, now: Date = .now, _ defaults: UserDefaults = .standard) {
        guard seconds > 0 else { return }
        let oldest = now.addingTimeInterval(-days * 86_400).timeIntervalSince1970
        let from = start.timeIntervalSince1970
        let kept = stretches(defaults).filter { $0.count == 2 && $0[1] >= oldest && $0 != [from, from + seconds] }
        defaults.set(kept + [[from, from + seconds]], forKey: key)
    }

    public static func covers(_ start: Date, seconds: Double, _ defaults: UserDefaults = .standard) -> Bool {
        guard seconds > 0 else { return false }
        let from = start.timeIntervalSince1970
        return stretches(defaults).contains { stretch in
            guard stretch.count == 2 else { return false }
            return min(stretch[1], from + seconds) - max(stretch[0], from) >= seconds * share
        }
    }

    private static func stretches(_ defaults: UserDefaults) -> [[Double]] {
        defaults.object(forKey: key) as? [[Double]] ?? []
    }
}
