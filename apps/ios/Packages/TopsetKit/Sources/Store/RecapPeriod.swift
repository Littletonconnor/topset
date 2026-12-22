import Foundation

/// What a recap covers: one calendar month or one calendar year, held as its first day.
public enum RecapPeriod: Hashable, Sendable {
    case month(Date)
    case year(Date)

    /// The month that holds `date`.
    public static func month(of date: Date, calendar: Calendar = .iso) -> RecapPeriod {
        .month(calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date))
    }

    /// The calendar year that holds `date`.
    public static func year(of date: Date, calendar: Calendar = .iso) -> RecapPeriod {
        .year(calendar.dateInterval(of: .year, for: date)?.start ?? calendar.startOfDay(for: date))
    }

    /// The period's first day.
    public var start: Date {
        switch self {
        case .month(let start), .year(let start): start
        }
    }

    private var unit: Calendar.Component {
        switch self {
        case .month: .month
        case .year: .year
        }
    }

    /// The first day to the first day of the period after it.
    public func interval(calendar: Calendar = .iso) -> DateInterval {
        DateInterval(start: start, end: calendar.date(byAdding: unit, value: 1, to: start) ?? start)
    }

    /// The first day of the month or year before.
    public func previousStart(calendar: Calendar = .iso) -> Date {
        calendar.date(byAdding: unit, value: -1, to: start) ?? start
    }

    /// "2026-11" for a month, as the server names it, and "2026" for a year.
    public func key(calendar: Calendar = .iso) -> String {
        let day = LocalDate.string(for: start, calendar: calendar)
        switch self {
        case .month: return String(day.prefix(7))
        case .year: return String(day.prefix(4))
        }
    }
}
