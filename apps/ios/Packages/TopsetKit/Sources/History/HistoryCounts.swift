import Foundation
import Store

/// Days trained this week: the blue days on the calendar, so two workouts on
/// one day count once. Always counted from today, so paging the calendar
/// leaves it alone. The month's count reads "2 this week" from it.
///
/// While a program runs, the week is the program's, seven days from the
/// weekday it started on, so Train and the calendar mean the same week.
/// Otherwise it runs Monday to Sunday.
enum HistoryCounts {
    static func week(
        _ starts: [Date], now: Date, program: ProgramCalendar? = nil, calendar: Calendar = .iso
    ) -> Int {
        guard
            let week = program?.weekInterval(containing: now) ?? calendar.dateInterval(of: .weekOfYear, for: now)
        else { return 0 }
        return Set(starts.filter(week.contains).map { calendar.startOfDay(for: $0) }).count
    }

    /// Every day either week can hold: six days back from today to six ahead.
    static func reach(now: Date, calendar: Calendar = .iso) -> DateInterval {
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let end = calendar.date(byAdding: .day, value: 7, to: today) ?? now
        return DateInterval(start: start, end: end)
    }
}
