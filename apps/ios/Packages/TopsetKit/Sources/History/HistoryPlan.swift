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
    /// What the running program's weeks changed, by its days.
    var weekChanges: [ProgramCalendar.WeekDay: DatedChange.Kind] = [:]
    /// Every rest, moved and lighter day of every program, whichever month it falls in.
    var changes: [DatedChange] = []

    /// What the plan was read for: the same key holds the same plan.
    var key: [String] = []

    init() {}

    /// - Parameters:
    ///   - overrides: the changes made for one week only that still stand. A program without any is never read.
    ///   - key: what the plan is read for.
    init(overrides: [SessionOverride], key: [String], from context: ModelContext) {
        self.key = key
        let active = Diagnostics.attempt { try context.fetch(ProgramQuery.active()) }?.first
        calendar = active?.calendar
        days = active?.current?.plan.days ?? []
        weekChanges = active?.weekChanges ?? [:]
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
                guard let date = cell.date, date >= today,
                    calendar.plans(date, days: days, changes: weekChanges)
                else { return nil }
                return cell.key
            })
    }

    /// What the running program plans on one day: each workout with its first two lifts.
    func rows(on date: Date) -> [PlannedRow] {
        guard let calendar else { return [] }
        return calendar.planned(on: date, days: days, changes: weekChanges).compactMap { planned in
            guard let day = days.first(where: { $0.dayKey == planned.dayKey }) else { return nil }
            return PlannedRow(week: planned.week, day: day, date: date)
        }
    }
}
