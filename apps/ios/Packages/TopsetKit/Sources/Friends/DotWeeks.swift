import Contracts
import Foundation
import Store

/// Three months of someone's lifting days, a week at a time: this week and the 12 before it.
struct DotWeeks: Equatable {
    static let count = 13

    /// How many days they lifted each week, oldest week first.
    let weeks: [Int]

    var total: Int { weeks.reduce(0, +) }

    /// - Parameters:
    ///   - days: "2026-12-18", in any order; a day outside the 13 weeks is left out.
    ///   - monday: this week's Monday.
    init(days: some Collection<String>, monday: String) {
        let starts = Self.starts(monday: monday)
        var weeks = Array(repeating: 0, count: Self.count)
        // The days sort as they are written, so each finds its week without becoming a date.
        for day in Set(days) {
            if let week = starts.lastIndex(where: { $0 <= day }), week < Self.count { weeks[week] += 1 }
        }
        self.weeks = weeks
    }

    /// Each person's dots by athlete id, for a list to hold; someone who hides their days has none.
    static func all(_ people: [FriendRecord], monday: String) -> [String: DotWeeks] {
        people.reduce(into: [:]) { dots, person in
            if person.week != nil { dots[person.athleteID] = DotWeeks(days: person.days, monday: monday) }
        }
    }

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
