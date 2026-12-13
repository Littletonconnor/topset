import Foundation

/// Which workouts an export holds: a preset the lifter picks from a menu, or
/// whole months they choose. Months are how lifters think about blocks, so a
/// custom range always starts on the 1st and ends with its last month.
public enum ExportRange: String, CaseIterable, Hashable, Sendable {
    case thisMonth = "this_month"
    case lastMonth = "last_month"
    case lastThreeMonths = "last_three_months"
    case thisYear = "this_year"
    case allTime = "all_time"
    case months

    /// The dates the export covers, from the start of the first day up to
    /// (not including) the start of the day after; nil for all time. `from`
    /// and `through` are only read for `.months`; any day in a month stands
    /// for that whole month.
    public func interval(
        now: Date = .now, from: Date? = nil, through: Date? = nil, calendar: Calendar = .current
    ) -> DateInterval? {
        let thisMonth = Self.monthStart(of: now, calendar: calendar)
        switch self {
        case .thisMonth:
            return Self.months(from: thisMonth, count: 1, calendar: calendar)
        case .lastMonth:
            return Self.months(from: Self.add(-1, to: thisMonth, calendar: calendar), count: 1, calendar: calendar)
        case .lastThreeMonths:
            return Self.months(from: Self.add(-2, to: thisMonth, calendar: calendar), count: 3, calendar: calendar)
        case .thisYear:
            let year = calendar.dateInterval(of: .year, for: now)?.start ?? thisMonth
            return Self.months(from: year, count: 12, calendar: calendar)
        case .allTime:
            return nil
        case .months:
            let first = Self.monthStart(of: from ?? now, calendar: calendar)
            let last = Self.monthStart(of: through ?? now, calendar: calendar)
            let (start, end) = first <= last ? (first, last) : (last, first)
            let count = (calendar.dateComponents([.month], from: start, to: end).month ?? 0) + 1
            return Self.months(from: start, count: count, calendar: calendar)
        }
    }

    /// The 1st of the month a date falls in, at midnight.
    public static func monthStart(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? date
    }

    private static func months(from start: Date, count: Int, calendar: Calendar) -> DateInterval {
        DateInterval(start: start, end: add(count, to: start, calendar: calendar))
    }

    private static func add(_ months: Int, to date: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .month, value: months, to: date) ?? date
    }
}
