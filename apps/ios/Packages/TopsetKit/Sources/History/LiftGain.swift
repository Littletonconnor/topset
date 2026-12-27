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

    /// Nil with fewer than two workouts to compare, and for a lift left alone for weeks.
    init?(_ number: LiftNumber, now: Date, calendar: Calendar = .current) {
        guard let latest = number.now, let last = number.line.last?.date, number.line.count > 1,
            let recent = calendar.date(byAdding: .day, value: -Self.recentDays, to: now), last >= recent,
            let start = Self.start(number, now: now, calendar: calendar)
        else { return nil }
        let measure = number.measure
        guard abs(latest - start.value) >= 0.01 else {
            gained = nil
            words = String(localized: "Same \(start.since)")
            return
        }
        let size = LiftDots.text(abs(latest - start.value), measure)
        let isGain = LiftDots.beats(latest, start.value, measure)
        gained = isGain ? size : nil
        words = isGain ? start.since : LiftDots.short(size, since: start.since, measure)
    }

    /// The number two months ago, or a month ago for someone newer, else the first one.
    private static func start(
        _ number: LiftNumber, now: Date, calendar: Calendar
    ) -> (value: Double, since: String)? {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return nil }
        for back in [2, 1] {
            guard let month = calendar.date(byAdding: .month, value: -back, to: thisMonth),
                let end = calendar.date(byAdding: .month, value: 1, to: month), let value = number.before(end)
            else { continue }
            let name = month.formatted(.dateTime.month(.wide))
            return (value, String(localized: "since \(name)"))
        }
        return number.line.first.map { ($0.value, ExerciseScreen.since($0.date, now: now)) }
    }
}
