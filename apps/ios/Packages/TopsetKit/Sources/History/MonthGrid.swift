import Foundation
import Store

/// One month laid out as calendar rows: blanks before the first day so it
/// lands under its weekday, then every day with its `localDate` key.
struct MonthGrid {
    struct Cell: Identifiable, Hashable {
        /// Negative for the leading blanks, else the day of the month.
        let id: Int
        let date: Date?
        let key: String?
        var number: Int? { date == nil ? nil : id }
    }

    let interval: DateInterval
    let cells: [Cell]
    /// Weekday letters in display order, Monday first unless a calendar says otherwise.
    let weekdayLetters: [String]

    init(month: Date, calendar: Calendar = .iso) {
        let start = calendar.dateInterval(of: .month, for: month)?.start ?? calendar.startOfDay(for: month)
        let end = calendar.date(byAdding: .month, value: 1, to: start) ?? month
        interval = DateInterval(start: start, end: end)
        let leading = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let count = calendar.range(of: .day, in: .month, for: start)?.count ?? 30
        let blanks = (0..<leading).map { Cell(id: -1 - $0, date: nil, key: nil) }
        let days = (1...count).compactMap { day -> Cell? in
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: start) else { return nil }
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            let key = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, day)
            return Cell(id: day, date: date, key: key)
        }
        cells = blanks + days
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        weekdayLetters = (0..<7).map { symbols[(calendar.firstWeekday - 1 + $0) % 7] }
    }

    /// Workouts per week across the part of the month that has happened.
    static func perWeek(sessions: Int, in interval: DateInterval, now: Date) -> Double {
        let end = min(interval.end, max(now, interval.start))
        let weeks = max(end.timeIntervalSince(interval.start) / (7 * 86_400), 1)
        return (Double(sessions) / weeks * 10).rounded() / 10
    }
}
