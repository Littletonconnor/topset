import Foundation
import Store

/// Days trained this week: the blue days on the calendar, so two workouts on
/// one day count once. Always counted from today, so paging the calendar
/// leaves it alone. The month's count reads "2 this week" from it.
enum HistoryCounts {
    static func week(_ starts: [Date], now: Date, calendar: Calendar = .iso) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return Set(starts.filter(week.contains).map { calendar.startOfDay(for: $0) }).count
    }
}
