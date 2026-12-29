import Foundation

/// A month of a lift's workouts, under its name.
nonisolated struct SessionMonth: Equatable, Identifiable, Sendable {
    /// "December", or "December 2025" for another year.
    let title: String
    /// Newest first.
    let rows: [SessionRows.Row]
    var id: String { title }

    /// The workouts since `start`, the latest month first.
    static func months(
        _ rows: [SessionRows.Row], since start: Date, now: Date = .now, calendar: Calendar = .current
    ) -> [SessionMonth] {
        var months: [[SessionRows.Row]] = []
        for row in rows.prefix(while: { $0.date >= start }) {
            if let last = months.last?.last, calendar.isDate(last.date, equalTo: row.date, toGranularity: .month) {
                months[months.count - 1].append(row)
            } else {
                months.append([row])
            }
        }
        return months.compactMap { rows in
            guard let date = rows.first?.date else { return nil }
            let month = Date.FormatStyle.dateTime.month(.wide)
            let isThisYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
            return SessionMonth(title: date.formatted(isThisYear ? month : month.year()), rows: rows)
        }
    }
}
