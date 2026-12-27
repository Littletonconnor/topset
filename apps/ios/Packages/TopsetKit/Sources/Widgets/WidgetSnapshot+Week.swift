import Activities
import Foundation

nonisolated extension WidgetSnapshot {
    /// The week as it is at `date`. Once the program has ended, a new week has no days left to do.
    func week(at date: Date, calendar: Calendar = .current) -> Week {
        var week = self.week.current(at: date, calendar: calendar)
        if let finishedOn, let start = week.start,
            LocalDateText.string(for: start, calendar: calendar) >= finishedOn
        {
            week.target = nil
            week.planned = []
        }
        return week
    }
}
