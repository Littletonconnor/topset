import Foundation

extension TrendChart {
    /// The dates the points span.
    var pointRange: ClosedRange<Date> {
        (points.first?.date ?? .now)...(points.last?.date ?? .now)
    }

    /// Points within a couple of weeks of each other are drawn over whole days.
    var isFewDays: Bool { dates == nil && ChartTicks.isFewDays(pointRange) }

    /// The x scale's dates: the shared range, whole days for a few days, else the points'.
    var xDomain: ClosedRange<Date>? {
        if let dates { return dates }
        return isFewDays ? ChartTicks.wholeDays(pointRange) : nil
    }

    /// Where the date labels go: under each day for a few days, else months or weeks.
    var xTicks: [Date] {
        if isFewDays { return ChartTicks.days(in: ChartTicks.wholeDays(pointRange)) }
        return ChartTicks.dates(in: dates ?? pointRange)
    }

    /// Whether the axis spans more than about two months, so it names months.
    var isLong: Bool {
        if let dates { return dates.upperBound.timeIntervalSince(dates.lowerBound) > 60 * 86_400 }
        return Self.isLong(points)
    }

    /// Room above and below a chart's lowest and highest value.
    static func domain(_ values: ClosedRange<Double>) -> ClosedRange<Double> {
        let (low, high) = (values.lowerBound, values.upperBound)
        let pad = max((high - low) * 0.15, max(abs(high) * 0.02, 1))
        return (low - pad)...(high + pad)
    }
}
