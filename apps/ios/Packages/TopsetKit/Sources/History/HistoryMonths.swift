import Foundation
import Store

/// The months History pages through, each as its first day.
enum HistoryMonths {
    /// The first day of the month `date` falls in.
    static func start(of date: Date, calendar: Calendar = .iso) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    /// Every month from the one `first` falls in to the one `now` does, oldest
    /// first. Just this month with no workouts yet, or one dated ahead of now.
    static func list(from first: Date?, to now: Date, calendar: Calendar = .iso) -> [Date] {
        let last = start(of: now, calendar: calendar)
        guard let first else { return [last] }
        var month = start(of: first, calendar: calendar)
        var months: [Date] = []
        while month < last {
            months.append(month)
            guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        months.append(last)
        return months
    }
}
