import Contracts
import Foundation
import Store

/// The week after a long break on the program's page: two sets of each lift a
/// workout, and the day all of them are back.
extension ProgramScreen {
    /// The easy week is on now, and selected.
    var isEasyWeek: Bool {
        guard let currentWeek, week == currentWeek else { return false }
        return program.calendar?.isEasy(week: week) == true
    }

    func easyDetail(_ plan: ProgramSpec, calendar: ProgramCalendar) -> String {
        guard week < plan.weeks, let first = firstDay(ofWeek: week + 1, plan, calendar: calendar) else {
            return String(localized: "Two sets of each lift.")
        }
        let day = first.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return String(localized: "All your sets are back on \(day).")
    }

    /// The first day the week trains, or the day it starts for a program on any days.
    private func firstDay(ofWeek week: Int, _ plan: ProgramSpec, calendar: ProgramCalendar) -> Date? {
        let dates = plan.days.compactMap { $0.weekday.map { calendar.date(week: week, weekday: $0) } }
        return dates.min() ?? calendar.firstDate(week: week)
    }
}
