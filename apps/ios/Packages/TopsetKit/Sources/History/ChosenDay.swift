import Foundation
import Store

/// The day of a month the lifter tapped: its name on the picture, and what the list under the calendar holds for it.
struct ChosenDay: Equatable {
    /// "2026-12-24".
    let key: String
    let date: Date

    /// The day's workouts, newest first, with what changed about its plan; what the program plans when nothing was
    /// lifted on it.
    /// - Parameter planned: the program's workouts that day, empty for a day gone by.
    func entries(_ rows: [TrainedMonth.Row], _ changes: [OffDays.Row], planned: [PlannedRow]) -> [MonthEntry] {
        let done = rows.filter { $0.key == key }
        let changed = changes.filter { LocalDate.string(for: $0.date) == key }
        return MonthEntry.list(done, changed) + (done.isEmpty ? planned.map(MonthEntry.planned) : [])
    }

    /// "Today", else "Thursday, Dec 24".
    func title(now: Date = .now) -> String {
        isToday(now) ? String(localized: "Today") : date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }

    /// "Today", else "Thu, Dec 24", where the whole name doesn't fit.
    func shortTitle(now: Date = .now) -> String {
        isToday(now) ? String(localized: "Today") : date.formatted(.dateTime.weekday().month(.abbreviated).day())
    }

    /// What the list says for a day with nothing on it.
    func nothing(now: Date = .now) -> String {
        if isToday(now) { return String(localized: "No workout yet") }
        return date > now ? String(localized: "Nothing planned") : String(localized: "No workout")
    }

    private func isToday(_ now: Date) -> Bool { key == LocalDate.string(for: now) }
}
