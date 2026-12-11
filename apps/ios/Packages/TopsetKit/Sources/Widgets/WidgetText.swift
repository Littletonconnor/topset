import Activities
import Foundation

/// The words and numbers the widgets print, in pounds, kept apart from the
/// views so they can be tested.
nonisolated enum WidgetText {
    /// "245 lb".
    static func pounds(_ value: Double) -> String {
        "\(Int(value.rounded())) lb"
    }

    /// "+15 lb", "−5 lb", or nil when nothing changed or there is no history.
    static func change(_ value: Double?) -> String? {
        guard let value, Int(value.rounded()) != 0 else { return nil }
        let whole = Int(value.rounded())
        return whole > 0 ? "+\(whole) lb" : "−\(-whole) lb"
    }

    /// "18.5k lb" for a week's tonnage; under 1,000 in full.
    static func tonnage(_ value: Double) -> String {
        guard value >= 1_000 else { return pounds(value) }
        let thousands = (value / 100).rounded() / 10
        return "\(thousands.formatted(.number.precision(.fractionLength(0...1))))k lb"
    }

    /// "2 of 4" with a program, "2" without.
    static func sessions(_ week: WidgetSnapshot.Week) -> String {
        week.target.map { "\(week.done) of \($0)" } ?? "\(week.done)"
    }

    /// Today or the weekday a session falls on, from its local date.
    static func when(_ session: WidgetSnapshot.Session, now: Date, calendar: Calendar = .current) -> String {
        let today = LocalDateText.string(for: now, calendar: calendar)
        guard session.localDate != today, let date = LocalDateText.date(session.localDate, calendar: calendar)
        else { return "Today" }
        return date.formatted(.dateTime.weekday(.wide))
    }
}

/// Local dates as the snapshot writes them, "2026-12-11". The widget
/// extension does not link Store, so it reads them here.
nonisolated enum LocalDateText {
    static func string(for date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func date(_ text: String, calendar: Calendar) -> Date? {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
