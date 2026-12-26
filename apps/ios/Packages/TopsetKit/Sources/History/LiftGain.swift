import Foundation
import Store
import Training

/// How far a lift has come, in words for its row: "22 lb" "since October", or
/// "Same since October". It counts from the month History's own answer does, or from the
/// lift's first workout when it is newer than that.
nonisolated struct LiftGain: Equatable, Sendable {
    /// "22 lb", "3 reps" or "0:25", for a gain.
    let gained: String?
    /// "since October" after a gain, or the whole line.
    let words: String

    /// A lift not done for this many days says when it last was, instead of how it is going.
    static let recentDays = 28
    /// Closer than 1% is the same, as in `StrengthAnswer`.
    static let level = 0.01

    /// Nil with fewer than two workouts to compare, and for a lift left alone for weeks.
    init?(_ trend: LiftTrend, now: Date, calendar: Calendar = .current) {
        guard let latest = trend.latest, let last = trend.dates.last, trend.values.count > 1,
            trend.dates.count == trend.values.count,
            let recent = calendar.date(byAdding: .day, value: -Self.recentDays, to: now), last >= recent,
            let start = Self.start(trend, now: now, calendar: calendar), start.value > 0
        else { return nil }
        let change = latest - start.value
        let size = Self.size(abs(change), trend)
        guard let size, abs(change) / start.value >= Self.level else {
            gained = nil
            words = String(localized: "Same \(start.since)")
            return
        }
        gained = change > 0 ? size : nil
        words = change > 0 ? start.since : String(localized: "\(size) lower \(start.since)")
    }

    /// The number two months ago, or a month ago for someone newer, else the first one.
    private static func start(_ trend: LiftTrend, now: Date, calendar: Calendar) -> (value: Double, since: String)? {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return nil }
        for back in [2, 1] {
            guard let month = calendar.date(byAdding: .month, value: -back, to: thisMonth),
                let end = calendar.date(byAdding: .month, value: 1, to: month),
                let index = trend.dates.lastIndex(where: { $0 < end }), index < trend.values.count - 1
            else { continue }
            let name = month.formatted(.dateTime.month(.wide))
            return (trend.values[index], String(localized: "since \(name)"))
        }
        guard let first = trend.dates.first, let value = trend.values.first else { return nil }
        return (value, ExerciseScreen.since(first, now: now))
    }

    /// The change in the figure's own unit; nil when it reads as nothing.
    private static func size(_ change: Double, _ trend: LiftTrend) -> String? {
        if let best = trend.best {
            return best.changeText(change, scale: trend.scale) == nil ? nil : best.text(change, scale: trend.scale)
        }
        if trend.climb == .reps {
            let reps = Int(change.rounded())
            return reps == 0 ? nil : reps == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps")
        }
        let text = loadLabel(change, whole: true)
        return text == loadLabel(0, whole: true) ? nil : text
    }

    /// Every lift's words, worked out once for the list.
    static func all(_ trends: [String: LiftTrend], now: Date) -> [String: LiftGain] {
        trends.compactMapValues { LiftGain($0, now: now) }
    }
}
