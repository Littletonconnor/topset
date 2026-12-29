import Contracts
import Foundation
import Store

/// The leaderboard's three months, a week at a time: this week and the 12 before it.
enum QuarterWeeks {
    static let count = 13

    /// A month's name over the week it starts in.
    struct Month: Equatable, Identifiable {
        let week: Int
        let name: String
        var id: Int { week }
    }

    /// The months the weeks cover: the first week's, then each one from the week its 1st falls in.
    static func months(monday: String, calendar: Calendar = .iso) -> [Month] {
        let mondays = starts(monday: monday).prefix(count).compactMap { LocalDate.date(from: $0, calendar: calendar) }
        var months: [Month] = []
        var last: Int?
        for (week, start) in mondays.enumerated() {
            // A week belongs to the month its Sunday is in.
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            let month = calendar.component(.month, from: end)
            guard month != last else { continue }
            last = month
            // Too few weeks of a month to fit its name before the next one's.
            if let before = months.last, week - before.week < 2 { months.removeLast() }
            months.append(Month(week: week, name: end.formatted(.dateTime.month(.abbreviated))))
        }
        // The same at the end: the name would run off the last week.
        if let newest = months.last, months.count > 1, newest.week > count - 2 { months.removeLast() }
        return months
    }

    /// Each week's Monday and the one after them all, oldest first; empty before the week is known.
    private static func starts(monday: String, calendar: Calendar = .iso) -> [String] {
        guard let this = LocalDate.date(from: monday, calendar: calendar) else { return [] }
        return (0...count).compactMap { place in
            calendar.date(byAdding: .day, value: (place - count + 1) * 7, to: this)
                .map { LocalDate.string(for: $0, calendar: calendar) }
        }
    }
}
