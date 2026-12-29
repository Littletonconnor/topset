import Contracts
import Foundation

/// A program's week as its page's picture and first lines tell it, before it starts.
extension ProgramSpec {
    /// Each day's first lift and what the day is called under it: "Mon", or "Day 1" on any days.
    public var weekLifts: [(exerciseID: String, name: String)] {
        days.enumerated().map { index, day in
            (
                day.prescriptions.first?.exerciseID ?? "other",
                day.weekday?.short ?? String(localized: "Day \(index + 1)")
            )
        }
    }

    /// "4 days a week, 6 weeks".
    public var daysAndWeeks: String {
        let each = days.count == 1 ? String(localized: "1 day a week") : String(localized: "\(days.count) days a week")
        return "\(each), \(length)"
    }

    /// "8 weeks".
    public var length: String { weeks == 1 ? String(localized: "1 week") : String(localized: "\(weeks) weeks") }

    /// The minutes a workout takes on average, to the nearest 5; nil with nothing in its days yet.
    public var minutesAWorkout: Int? {
        let timed = days.filter { !$0.prescriptions.isEmpty }.map { PlanText.minutes($0) }
        guard !timed.isEmpty else { return nil }
        let average = Double(timed.reduce(0, +)) / Double(timed.count)
        return max(5, Int((average / 5).rounded()) * 5)
    }
}
