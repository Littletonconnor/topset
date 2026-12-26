import Foundation
import Training

/// When to be in bed for the sleep the lifter is short of, from when they fall
/// asleep and wake up now. Up at the same time, earlier to bed.
public struct Bedtime: Codable, Hashable, Sendable {
    /// One night's sleep, start to end.
    struct Night: Equatable {
        var asleep: Date
        var woke: Date
    }

    /// Minutes after midnight.
    public let bed: Int
    public let wake: Int
    /// Minutes earlier than now.
    public let earlier: Int

    static let day = 1440
    /// Room to put the phone down before bed.
    private static let notice = 30
    /// Nights the reminder comes before it stops by itself.
    static let nights = 7
    /// Bedtimes move in quarters of an hour, and by no more than anyone could keep up.
    private static let step = 15
    private static let moves = 30...120

    public init(bed: Int, wake: Int, earlier: Int) {
        self.bed = bed
        self.wake = wake
        self.earlier = earlier
    }

    /// - Parameter short: minutes of sleep missing a night.
    init?(_ nights: [Night], short: Double, calendar: Calendar = .current) {
        guard !nights.isEmpty else { return nil }
        // Counted from noon, so a bedtime either side of midnight stays in order.
        let asleep = Pace.median(nights.map { Double(Self.sinceNoon($0.asleep, calendar)) })
        let woke = Pace.median(nights.map { Double(Self.sinceNoon($0.woke, calendar)) })
        let steps = Int((short / Double(Self.step)).rounded()) * Self.step
        earlier = min(max(steps, Self.moves.lowerBound), Self.moves.upperBound)
        bed = Self.clock(Self.quarter(asleep - Double(earlier), .down))
        wake = Self.clock(Self.quarter(woke, .toNearestOrAwayFromZero))
    }

    /// When the phone says so, in minutes after midnight.
    public var reminder: Int { (bed - Self.notice + Self.day) % Self.day }

    /// The next seven evenings' reminders, tonight's too while it is still to come.
    func reminders(from now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let all = (0...Self.nights).compactMap { night in
            calendar.date(byAdding: .day, value: night, to: today).flatMap {
                calendar.date(bySettingHour: reminder / 60, minute: reminder % 60, second: 0, of: $0)
            }
        }
        return Array(all.filter { $0 > now }.prefix(Self.nights))
    }

    private static func sinceNoon(_ date: Date, _ calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return ((parts.hour ?? 0) * 60 + (parts.minute ?? 0) + day / 2) % day
    }

    private static func quarter(_ minutes: Double, _ rule: FloatingPointRoundingRule) -> Int {
        Int((minutes / Double(step)).rounded(rule)) * step
    }

    /// Minutes since noon as minutes after midnight.
    private static func clock(_ sinceNoon: Int) -> Int { (sinceNoon + day / 2 + day) % day }
}

/// When the lifter fell asleep each night, by the day they woke up. Read from
/// Apple Health with the night's length and kept on this phone only.
public enum SleepStarts {
    static let key = "sleep.starts"
    /// As far back as a week's answer looks.
    static let daysKept = 45

    public static func keep(_ starts: [String: Date], defaults: UserDefaults = .standard) {
        guard let last = starts.keys.max() else { return }
        let first = LocalDay.adding(-daysKept, to: last)
        let kept = read(defaults).merging(starts) { _, new in new }.filter { $0.key > first }
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(kept) }) else { return }
        defaults.set(data, forKey: key)
    }

    static func read(_ defaults: UserDefaults) -> [String: Date] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        return Diagnostics.attempt { try JSONDecoder().decode([String: Date].self, from: data) } ?? [:]
    }
}
