import Foundation

/// Where a chart's date labels go: at most four, on the first of a month (or
/// of a week, for a short range), and none so close to the right edge that
/// its label would be cut to "…".
nonisolated enum ChartTicks {
    /// The most labels under a chart.
    static let most = 4
    /// Labels this close to the end, as a share of the span, are left out.
    static let edge = 0.1

    static func dates(in range: ClosedRange<Date>, calendar: Calendar = .current) -> [Date] {
        let span = range.upperBound.timeIntervalSince(range.lowerBound)
        guard span > 0 else { return [] }
        let long = span > 60 * 86_400
        let unit: Calendar.Component = long ? .month : .weekOfYear
        let between = calendar.dateComponents([unit], from: range.lowerBound, to: range.upperBound)
        let count = max(1, between.value(for: unit) ?? 1)
        let step = max(1, Int((Double(count) / Double(most)).rounded(.up)))
        guard let first = calendar.dateInterval(of: unit, for: range.lowerBound)?.start else { return [] }
        let last = range.upperBound.addingTimeInterval(-span * edge)
        var ticks: [Date] = []
        var tick = first
        while tick <= last {
            if tick >= range.lowerBound { ticks.append(tick) }
            guard let next = calendar.date(byAdding: unit, value: step, to: tick) else { break }
            tick = next
        }
        return ticks
    }
}
