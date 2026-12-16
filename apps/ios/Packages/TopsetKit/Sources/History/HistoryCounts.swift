import Foundation
import Store

/// Days trained this week, this month and this year: the blue days on the
/// calendar, so two workouts on one day count once. Always counted from
/// today so paging the calendar leaves them alone. The month's count reads
/// "2 this week" from it.
struct HistoryCounts: Equatable {
    var week = 0
    var month = 0
    var year = 0

    init() {}

    init(_ starts: [Date], now: Date, calendar: Calendar = .iso) {
        let week = calendar.dateInterval(of: .weekOfYear, for: now)
        let month = calendar.dateInterval(of: .month, for: now)
        let year = calendar.dateInterval(of: .year, for: now)
        let days = Set(starts.map { calendar.startOfDay(for: $0) })
        for start in days {
            if week?.contains(start) == true { self.week += 1 }
            if month?.contains(start) == true { self.month += 1 }
            if year?.contains(start) == true { self.year += 1 }
        }
    }

    /// The span the counts read: the start of this year or this week,
    /// whichever is earlier (a week can begin in December), to the later end.
    static func interval(now: Date, calendar: Calendar = .iso) -> DateInterval {
        let spans = [Calendar.Component.weekOfYear, .year].compactMap { calendar.dateInterval(of: $0, for: now) }
        let start = spans.map(\.start).min() ?? now
        let end = spans.map(\.end).max() ?? now
        return DateInterval(start: start, end: end)
    }
}
