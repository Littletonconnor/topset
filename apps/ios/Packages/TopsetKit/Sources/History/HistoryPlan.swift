import Contracts
import Foundation
import Store
import SwiftData

/// What the calendar needs from the lifter's programs, read once for every month it shows. Each month used to read the
/// programs for itself, several times as it appeared, and an arrow tap waited for all of it.
struct HistoryPlan {
    /// The running program's weeks; nil without one.
    var calendar: ProgramCalendar?
    /// The running program's days.
    var days: [ProgramDay] = []
    /// Every rest, moved and lighter day of every program, whichever month it falls in.
    var changes: [DatedChange] = []

    init() {}

    /// - Parameter overrides: the changes made for one week only that still stand. A program without any is never read.
    init(overrides: [SessionOverride], from context: ModelContext) {
        let active = Diagnostics.attempt { try context.fetch(ProgramQuery.active()) }?.first
        calendar = active?.calendar
        days = active?.current?.plan.days ?? []
        let book = ProgramBook(context: context)
        let changed = Dictionary(overrides.compactMap(\.program).map { ($0.id, $0) }) { first, _ in first }
        changes = changed.values.flatMap { program -> [DatedChange] in
            guard let weeks = program.calendar?.weeks, weeks >= 1 else { return [] }
            return book.datedChanges(in: program, weeks: 1...weeks)
        }
    }

    /// The month's days the running program plans from today on; none for a month gone by, which shows only what was
    /// lifted.
    func planned(in grid: MonthGrid, now: Date) -> Set<String> {
        let today = Calendar.iso.startOfDay(for: now)
        guard let calendar, grid.interval.end > today else { return [] }
        return Set(
            grid.cells.compactMap { cell in
                guard let date = cell.date, date >= today, calendar.plans(date, days: days) else { return nil }
                return cell.key
            })
    }
}
