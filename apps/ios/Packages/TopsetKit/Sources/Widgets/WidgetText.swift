import Activities
import Foundation

/// The words and numbers the widgets print, in the lifter's unit, kept apart
/// from the views so they can be tested.
nonisolated enum WidgetText {
    /// "245", "110": a lift's estimate as a whole number in the lifter's unit.
    static func figure(_ lift: WidgetSnapshot.Lift) -> String {
        String(Int(lift.shown(lift.e1rmLb).rounded()))
    }

    /// "+15 lb", "−5 kg", or nil when nothing changed or there is no history.
    static func change(_ lift: WidgetSnapshot.Lift) -> String? {
        guard let pounds = lift.changeLb else { return nil }
        let whole = Int(lift.shown(pounds).rounded())
        guard whole != 0 else { return nil }
        return whole > 0 ? "+\(whole) \(lift.unitSymbol)" : "−\(-whole) \(lift.unitSymbol)"
    }

    /// The week read out by VoiceOver: "2 of 4 days lifted this week", "1 day lifted this week".
    static func spoken(_ week: WidgetSnapshot.Week) -> String {
        week.target.map { "\(week.done) of \($0) days lifted this week" }
            ?? "\(week.done) \(week.done == 1 ? "day" : "days") lifted this week"
    }

    /// Today or the weekday a session falls on, from its local date. A week or more
    /// away the weekday alone would read as this one, so it says the date.
    static func when(_ session: WidgetSnapshot.Session, now: Date, calendar: Calendar = .current) -> String {
        let today = LocalDateText.string(for: now, calendar: calendar)
        guard session.localDate != today, let date = LocalDateText.date(session.localDate, calendar: calendar)
        else { return "Today" }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: date).day ?? 0
        guard days < 7 else { return date.formatted(.dateTime.month(.abbreviated).day()) }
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
