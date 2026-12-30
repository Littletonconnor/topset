import Foundation
import Store

/// One month laid out as calendar rows: blanks before the first day so it
/// lands under its weekday, then every day with its `localDate` key.
nonisolated struct MonthGrid {
    nonisolated struct Cell: Identifiable, Hashable {
        /// Negative for the leading blanks, else the day of the month.
        let id: Int
        let date: Date?
        let key: String?
        var number: Int? { date == nil ? nil : id }
    }

    /// Seven days side by side, blanks on both ends included.
    nonisolated struct Week: Identifiable {
        let id: Int
        let days: [Cell]
    }

    let interval: DateInterval
    let cells: [Cell]
    /// Weekday letters in display order, Monday first unless a calendar says otherwise.
    let weekdayLetters: [String]
    /// Blank cells after the last day, so every month fills six weeks and
    /// months side by side are one height.
    var trailingBlanks: Int { max(0, 7 * 6 - cells.count) }

    /// The cells a week at a time, the last one filled up with blanks so its days stay under their letters.
    var weeks: [Week] {
        stride(from: 0, to: cells.count, by: 7).map { first in
            let days = Array(cells[first..<min(first + 7, cells.count)])
            let blanks = (days.count..<7).map { Cell(id: -10 - $0, date: nil, key: nil) }
            return Week(id: first / 7, days: days + blanks)
        }
    }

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
}
