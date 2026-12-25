/// Cutting a log into stretches of weeks on about the same sets, and what a
/// lift gained in each.
extension OwnSets {
    /// Weeks a stretch needs before its gain means anything, and the lift's days in it.
    static let leastWeeks = 5
    static let leastDays = 5
    /// A week with under this share of the usual sets was cut short: it says nothing, and ends nothing.
    private static let shortWeek = 0.6
    /// Weeks off that end a stretch.
    private static let breakWeeks = 3
    private static let daysInMonth = 30.4
    /// Body weight falling by this share a month slows every lift, whatever the sets.
    private static let losing = 0.01

    /// Weeks on about the same sets, still being gathered.
    struct Span {
        var weeks: [Week]
        var from: String { weeks.first?.weekOf ?? "" }
        var to: String { LocalDay.adding(6, to: weeks.last?.weekOf ?? "") }
        var sets: Double { Pace.median(weeks.map(\.sets)) }

        func takes(_ week: Week) -> Bool { abs(week.sets - sets) <= OwnSets.same && !isOver(by: week) }

        /// A break, or the first week after one, starts again.
        func isOver(by week: Week) -> Bool {
            LocalDay.daysBetween(weeks.last?.weekOf ?? "", week.weekOf) > OwnSets.breakWeeks * 7
        }
    }

    static func spans(_ weeks: [Week]) -> [Span] {
        var spans: [Span] = []
        for week in weeks where week.sets > 0 {
            guard let last = spans.last else {
                spans.append(Span(weeks: [week]))
                continue
            }
            if last.takes(week) {
                spans[spans.count - 1].weeks.append(week)
            } else if last.isOver(by: week) || last.weeks.count < leastWeeks || week.sets >= last.sets * shortWeek {
                spans.append(Span(weeks: [week]))
            }
        }
        return joined(spans.filter { $0.weeks.count > 1 }).filter { $0.weeks.count >= leastWeeks }
    }

    /// One odd week splits a stretch in two: put back together what belongs together.
    private static func joined(_ spans: [Span]) -> [Span] {
        spans.reduce(into: []) { joined, span in
            if let last = joined.last, let first = span.weeks.first, abs(last.sets - span.sets) <= same,
                !last.isOver(by: first)
            {
                joined[joined.count - 1].weeks += span.weeks
            } else {
                joined.append(span)
            }
        }
    }

    /// A straight line through the lift's days in these weeks; nil with too few of them, or all bunched together.
    static func stretch(_ span: Span, points: [PacePoint]) -> Stretch? {
        let own = points.filter { $0.localDate >= span.from && $0.localDate <= span.to }
        guard own.count >= leastDays, let first = own.first, let last = own.last,
            LocalDay.daysBetween(first.localDate, last.localDate) >= (leastWeeks - 2) * 7
        else { return nil }
        let line = SetsLine(own.map { (Double(LocalDay.daysBetween(first.localDate, $0.localDate)), $0.e1rmLb) })
        return Stretch(
            sets: Int(span.sets.rounded()), from: span.from, to: span.to, lbMonth: line.slope * daysInMonth,
            doubt: line.doubt * daysInMonth)
    }

    /// The first two weeks' average weight against the last two's.
    static func isLosing(_ span: Span, _ weighIns: [BodyEntry]) -> Bool {
        let start = weighIns.filter {
            $0.localDate >= span.from && $0.localDate < LocalDay.adding(14, to: span.from)
        }
        let end = weighIns.filter { $0.localDate > LocalDay.adding(-14, to: span.to) && $0.localDate <= span.to }
        guard !start.isEmpty, !end.isEmpty else { return false }
        let average = { (days: [BodyEntry]) in days.map(\.value).reduce(0, +) / Double(days.count) }
        let months = Double(LocalDay.daysBetween(span.from, span.to) - 13) / daysInMonth
        return (average(end) - average(start)) / average(start) / months <= -losing
    }
}

/// A least-squares line, with one standard error for its slope.
private struct SetsLine {
    let slope: Double
    let doubt: Double

    init(_ points: [(x: Double, y: Double)]) {
        let count = Double(points.count)
        let middle = (
            x: points.map(\.x).reduce(0, +) / count, y: points.map(\.y).reduce(0, +) / count
        )
        let spread = points.map { ($0.x - middle.x) * ($0.x - middle.x) }.reduce(0, +)
        let slope = points.map { ($0.x - middle.x) * ($0.y - middle.y) }.reduce(0, +) / spread
        let missed = points.map { point in
            let off = point.y - middle.y - slope * (point.x - middle.x)
            return off * off
        }
        self.slope = slope
        doubt = (missed.reduce(0, +) / (count - 2) / spread).squareRoot()
    }
}
