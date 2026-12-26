import Foundation

/// A day as people say it in a line.
public enum DayText {
    /// "today", "yesterday", "tomorrow", "Tuesday" within the week either way, then "Dec 3".
    ///
    /// - Parameter localDate: "2026-12-26"; anything else comes back as it is.
    public static func when(_ localDate: String, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let date = LocalDate.date(from: localDate, calendar: calendar) else { return localDate }
        let days =
            calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
            ).day ?? 0
        return switch days {
        case 0: String(localized: "today")
        case -1: String(localized: "yesterday")
        case 1: String(localized: "tomorrow")
        case -6 ... -2, 2...6: date.formatted(.dateTime.weekday(.wide))
        default: date.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}
