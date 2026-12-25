import Foundation
import HistoryFiles

extension HistoryFile {
    /// What a file brings in, as Import history lists it.
    public struct Summary: Sendable, Hashable {
        public var workouts: Int
        public var sets: Int
        public var firstDate: String
        public var lastDate: String
    }

    func summary(calendar: Calendar = .current) -> Summary {
        let dates = workouts.map(\.startedAt).sorted()
        return Summary(
            workouts: workouts.count,
            sets: workouts.reduce(0) { total, workout in total + workout.exercises.reduce(0) { $0 + $1.sets.count } },
            firstDate: dates.first.map { LocalDate.string(for: $0, calendar: calendar) } ?? "",
            lastDate: dates.last.map { LocalDate.string(for: $0, calendar: calendar) } ?? ""
        )
    }

    /// A file's first and last workout days, "2024-01-08" and "2026-12-11",
    /// as "Jan 2024 to Dec 2026"; a single month reads once.
    public static func monthSpan(first: String, last: String) -> String {
        let from = monthYear(first)
        let to = monthYear(last)
        return from == to ? from : String(localized: "\(from) to \(to)")
    }

    /// "2024-01-08" as "Jan 2024"; anything else as it was.
    private static func monthYear(_ day: String) -> String {
        guard let date = try? dayStyle.parse(day) else { return day }
        return date.formatted(monthStyle)
    }

    /// Made once, not per row: building formatters in a view body costs frames.
    private static let dayStyle = Date.ISO8601FormatStyle(timeZone: utc).year().month().day()
    private static let monthStyle: Date.FormatStyle = {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).year()
        style.timeZone = utc
        return style
    }()
    private static let utc = TimeZone(identifier: "UTC") ?? .gmt
}
