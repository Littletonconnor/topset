import Foundation

/// Where a chart's labels go: at most four dates, on the first of a month (or
/// of a week, for a short range, or under a day for a few days), none so close
/// to the right edge that its label would be cut to "…"; and times on whole
/// minutes.
nonisolated enum ChartTicks {
    /// The most labels under a chart.
    static let most = 4
    /// Labels this close to the end, as a share of the span, are left out.
    static let edge = 0.1
    /// Points closer together than this are drawn over whole days, labelled by day.
    static let fewDays: TimeInterval = 14 * 86_400
    /// Steps a time axis may take, in seconds: 15 s up to an hour.
    static let timeSteps: [Double] = [15, 30, 60, 120, 300, 600, 900, 1800, 3600]

    /// Whether points between these dates are drawn over whole days.
    static func isFewDays(_ range: ClosedRange<Date>) -> Bool {
        range.upperBound.timeIntervalSince(range.lowerBound) < fewDays
    }

    /// From the start of the first day to the end of the last, so a day's
    /// points sit over its label and never against the chart's edges.
    static func wholeDays(_ range: ClosedRange<Date>, calendar: Calendar = .current) -> ClosedRange<Date> {
        let start = calendar.startOfDay(for: range.lowerBound)
        let lastDay = calendar.startOfDay(for: range.upperBound)
        let end = calendar.date(byAdding: .day, value: 1, to: lastDay) ?? range.upperBound
        return start...max(end, start)
    }

    /// Noon of a day (or of every few days) across whole days, so each label
    /// sits under its own day's points.
    static func days(in range: ClosedRange<Date>, calendar: Calendar = .current) -> [Date] {
        let start = calendar.startOfDay(for: range.lowerBound)
        let count = calendar.dateComponents([.day], from: start, to: range.upperBound).day ?? 0
        guard count > 0 else { return [] }
        let step = max(1, Int((Double(count) / Double(most)).rounded(.up)))
        let last = range.upperBound.addingTimeInterval(-range.upperBound.timeIntervalSince(start) * edge)
        return stride(from: step / 2, to: count, by: step).compactMap { index in
            guard let day = calendar.date(byAdding: .day, value: index, to: start),
                let noon = calendar.date(byAdding: .hour, value: 12, to: day), noon <= last
            else { return nil }
            return noon
        }
    }

    /// The smallest whole step that puts at most four times on an axis of
    /// seconds, so labels read 17:00, 18:00 and never 16:40, 17:30.
    static func timeStep(_ range: ClosedRange<Double>) -> Double {
        let wanted = (range.upperBound - range.lowerBound) / Double(most)
        return timeSteps.first { $0 >= wanted } ?? timeSteps[timeSteps.count - 1]
    }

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
