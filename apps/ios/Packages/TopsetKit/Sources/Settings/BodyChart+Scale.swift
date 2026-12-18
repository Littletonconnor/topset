import Charts
import Contracts
import Foundation
import Store
import Training

/// The chart's numbers: which spans to offer, its points, and axes that read
/// in whole numbers and plain dates.
extension BodyChart {
    static func xTicks(_ span: Span) -> AxisMarkValues {
        switch span {
        case .month: .stride(by: .weekOfYear)
        case .quarter: .stride(by: .month)
        case .year: .stride(by: .month, count: 3)
        case .all: .automatic(desiredCount: 4)
        }
    }

    static func xFormat(_ span: Span) -> Date.FormatStyle {
        switch span {
        case .month: .dateTime.month(.abbreviated).day()
        case .quarter, .year: .dateTime.month(.abbreviated)
        case .all: .dateTime.month(.abbreviated).year(.twoDigits)
        }
    }

    /// The chart's points, oldest first, in the lifter's unit: each day's
    /// value and the average of the 7 days ending on it.
    static func points(_ days: [BodyQuery.Day], kind: MetricKind, span: Span, now: Date = .now) -> [Point] {
        let oldestFirst = days.reversed().map { $0 }
        let cutoff = span.days.map { LocalDay.adding(-$0, to: LocalDate.string(for: now)) }
        return oldestFirst.enumerated().compactMap { index, day in
            if let cutoff, day.localDate < cutoff { return nil }
            let from = LocalDay.adding(-(BodyTrend.averageDays - 1), to: day.localDate)
            let window = oldestFirst[...index].reversed().prefix { $0.localDate >= from }.map(\.value)
            let average = window.reduce(0, +) / Double(window.count)
            return Point(
                id: day.localDate, date: day.measuredAt, value: BodyText.shown(kind, day.value),
                average: BodyText.shown(kind, average), storedValue: day.value, storedAverage: average)
        }
    }

    static func nearest(_ date: Date, in points: [Point]) -> Point? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    /// The spans worth offering: 1M always, then each longer span only once
    /// the oldest entry is older than the span before it, so no two spans
    /// draw the same chart.
    static func spans(_ days: [BodyQuery.Day], now: Date = .now) -> [Span] {
        guard let oldest = days.last?.localDate else { return [.month] }
        let today = LocalDate.string(for: now)
        var offered: [Span] = [.month]
        for (shorter, longer) in zip(Span.allCases, Span.allCases.dropFirst()) {
            guard let back = shorter.days, oldest < LocalDay.adding(-back, to: today) else { break }
            offered.append(longer)
        }
        return offered
    }

    /// `picked` while it's still offered; once deleted entries take a span
    /// away, the span the chart opens on. Only that fallback walks the days.
    static func shown(_ picked: Span, offered: [Span], days: [BodyQuery.Day], now: Date = .now) -> Span {
        offered.contains(picked) ? picked : defaultSpan(days, now: now)
    }

    /// The shortest offered span from 3M up that holds at least 3 days, so a
    /// lifter sees a trend rather than two dots; else the longest offered.
    static func defaultSpan(_ days: [BodyQuery.Day], now: Date = .now) -> Span {
        let offered = spans(days, now: now)
        let today = LocalDate.string(for: now)
        let candidates = offered.filter { $0 != .month || offered.count == 1 }
        return candidates.first { span in
            let cutoff = span.days.map { LocalDay.adding(-$0, to: today) }
            return days.count { day in cutoff.map { day.localDate >= $0 } ?? true } >= 3
        } ?? offered.last ?? .month
    }

    /// The span's dates, from its first day to today; everything runs from
    /// the first entry.
    static func xDomain(_ points: [Point], span: Span, now: Date = .now) -> ClosedRange<Date> {
        let start =
            span.days.map { now.addingTimeInterval(-Double($0) * 86_400) }
            ?? points.first?.date ?? now.addingTimeInterval(-30 * 86_400)
        return min(start, now)...max(now, points.last?.date ?? now)
    }

    /// Whole numbers, at least 2 units each side of the line, so a steady
    /// weight sits mid-chart instead of under ".5" labels.
    static func domain(_ points: [Point]) -> ClosedRange<Double> {
        let values = points.flatMap { [$0.value, $0.average] }
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let pad = max((high - low) * 0.15, 1)
        var lower = (low - pad).rounded(.down)
        var upper = (high + pad).rounded(.up)
        if upper - lower < 4 {
            let middle = ((low + high) / 2).rounded()
            lower = middle - 2
            upper = middle + 2
        }
        return lower...upper
    }

    /// Three whole-number ticks: the bottom, the middle and the top.
    static func yTicks(_ domain: ClosedRange<Double>) -> [Double] {
        let middle = ((domain.lowerBound + domain.upperBound) / 2).rounded()
        return [domain.lowerBound, middle, domain.upperBound]
    }
}
