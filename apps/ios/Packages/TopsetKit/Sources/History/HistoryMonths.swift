import Foundation
import Store

/// The months History pages through, each as its first day.
enum HistoryMonths {
    /// Months to page either side of this one, however new the lifter is.
    private static let reach = 12

    /// The first day of the month `date` falls in.
    static func start(of date: Date, calendar: Calendar = .iso) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    /// The first day of the month before the one that starts on `month`.
    static func before(_ month: Date, calendar: Calendar = .iso) -> Date {
        start(of: month.addingTimeInterval(-86_400), calendar: calendar)
    }

    /// Every month the calendar opens, oldest first: a year back, or to the
    /// first workout's month when that is longer ago, and a year ahead for the
    /// days a program plans. Never just one, so there is always a month either side.
    static func list(from first: Date?, around now: Date, calendar: Calendar = .iso) -> [Date] {
        let current = start(of: now, calendar: calendar)
        let trained = first.map { -away(start(of: $0, calendar: calendar), from: now, calendar: calendar) } ?? 0
        return (min(trained, -reach)...reach).compactMap {
            calendar.date(byAdding: .month, value: $0, to: current)
        }
    }

    /// Months from `month` forward to the one `now` is in: 0 on this month, 1
    /// on last month, -1 on next month.
    static func away(_ month: Date, from now: Date, calendar: Calendar = .iso) -> Int {
        let shown = calendar.dateComponents([.year, .month], from: month)
        let current = calendar.dateComponents([.year, .month], from: now)
        return ((current.year ?? 0) - (shown.year ?? 0)) * 12 + (current.month ?? 0) - (shown.month ?? 0)
    }

    /// How far along a row of equal pages the page at `index` sits, 0 to 1:
    /// the scroll anchor that opens the pager on it.
    static func position(of index: Int, in count: Int) -> Double {
        count > 1 ? Double(index) / Double(count - 1) : 0
    }
}
