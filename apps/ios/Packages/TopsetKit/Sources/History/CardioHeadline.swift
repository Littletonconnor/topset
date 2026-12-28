import Foundation
import Store
import Training

/// The big number in a cardio page's sky: everything done in the span.
nonisolated struct CardioHeadline: Hashable, Sendable {
    /// "141" and "min", "94" and "hours" or "8.7" and "mi".
    let number: String
    let unit: String
    /// "This week", or the day of the last one when the span has none.
    let name: String
    /// "148 by Thursday last week", as much of it as this one has had; nil without any by then.
    let before: String?

    /// Minutes read well up to here, then hours.
    private static let hoursFrom = 36_000.0

    /// - Parameter runs: everything on the page, newest first; nil without any.
    init?(_ runs: [RunSummary], measure: CardioMeasure, in buckets: CardioBuckets, now: Date) {
        guard let latest = runs.first, let oldest = runs.last else { return nil }
        let start = buckets.all.first?.id ?? ""
        let within = runs.filter { $0.localDate >= start }.map(measure.amount).reduce(0, +)
        guard within > 0 else {
            // Never a zero: the last day there was some.
            let day = runs.filter { $0.localDate == latest.localDate }.map(measure.amount).reduce(0, +)
            (number, unit) = Self.figure(day, measure, inHours: day >= Self.hoursFrom)
            name = RunningWords().date(latest.startedAt, now: now)
            before = nil
            return
        }
        let inHours = within >= Self.hoursFrom
        (number, unit) = Self.figure(within, measure, inHours: inHours)
        name =
            buckets.span == .all
            ? String(localized: "Since \(oldest.startedAt.formatted(.dateTime.month(.abbreviated).year()))")
            : buckets.span.name
        let old = buckets.beforeSoFar.map { days in
            runs.filter { days.contains($0.localDate) }.map(measure.amount).reduce(0, +)
        }
        // In the big number's own unit, so the two compare at a glance.
        before = old.flatMap {
            $0 > 0 ? Self.beforeText(Self.figure($0, measure, inHours: inHours).number, in: buckets, now: now) : nil
        }
    }

    /// A week says how much of the last one it is set against, until its Sunday, when that is all of it.
    private static func beforeText(_ amount: String, in buckets: CardioBuckets, now: Date) -> String {
        guard buckets.span == .week, buckets.beforeSoFar != buckets.before else { return buckets.span.before(amount) }
        return String(localized: "\(amount) by \(now.formatted(.dateTime.weekday(.wide))) last week")
    }

    private static func figure(
        _ amount: Double, _ measure: CardioMeasure, inHours: Bool
    ) -> (number: String, unit: String) {
        guard measure == .time, inHours else { return measure.figure(amount) }
        return ((amount / 3600).formatted(.number.precision(.fractionLength(0))), String(localized: "hours"))
    }
}
