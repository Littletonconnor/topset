import Foundation

/// The lifts that keep being taken when the lifter gets to them. A lift
/// swapped for today alone before its first set was most likely in use, and
/// gyms fill up the same way each week, so two of those on one weekday inside
/// four weeks make it "often taken on Mondays". Kept on the phone: it is about
/// a gym at an hour, not about training.
public enum TakenLifts {
    static let key = "workout.taken"
    /// Older swaps no longer say how busy the gym is.
    static let weeks = 4
    /// Once is chance.
    static let timesToCount = 2

    /// Notes a swap for today only, made before any set of the lift.
    public static func note(
        _ exerciseID: String, at date: Date = .now, calendar: Calendar = .current, in defaults: UserDefaults = .standard
    ) {
        let entry = "\(LocalDate.string(for: date, calendar: calendar)) \(exerciseID)"
        var kept = recent(at: date, calendar: calendar, in: defaults)
        guard !kept.contains(entry) else { return }
        kept.append(entry)
        defaults.set(kept, forKey: key)
        Diagnostics.note("lift swapped before its first set", area: "workout", ["kept": .int(kept.count)])
    }

    /// The lifts often taken on this date's weekday.
    public static func often(
        on date: Date = .now, calendar: Calendar = .current, in defaults: UserDefaults = .standard
    ) -> Set<String> {
        let weekday = calendar.component(.weekday, from: date)
        let today = LocalDate.string(for: date, calendar: calendar)
        var times: [String: Int] = [:]
        for entry in recent(at: date, calendar: calendar, in: defaults) where !entry.hasPrefix(today) {
            let parts = entry.split(separator: " ", maxSplits: 1).map(String.init)
            guard parts.count == 2, let day = LocalDate.date(from: parts[0], calendar: calendar),
                calendar.component(.weekday, from: day) == weekday
            else { continue }
            times[parts[1], default: 0] += 1
        }
        return Set(times.filter { $0.value >= timesToCount }.keys)
    }

    /// The account left this phone.
    public static func forget(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }

    /// "2026-12-21 leg-press" for each swap in the last four weeks, oldest first.
    private static func recent(at date: Date, calendar: Calendar, in defaults: UserDefaults) -> [String] {
        let start = calendar.date(byAdding: .day, value: -7 * weeks, to: date) ?? date
        let since = LocalDate.string(for: start, calendar: calendar)
        return (defaults.stringArray(forKey: key) ?? []).filter { $0 >= since }
    }
}
