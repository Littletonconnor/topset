import Contracts
import Foundation
import SwiftData

/// The program's dated changes, for the screens outside Programs: Home's
/// today and History's month.
extension ProgramBook {
    /// Each day of the program that a week's overrides changed, in the given
    /// weeks, by week then the day's order. A day with every override undone
    /// is left out.
    public func datedChanges(in program: Program, weeks: ClosedRange<Int>) -> [DatedChange] {
        guard let calendar = program.calendar, let days = program.current?.plan.days else { return [] }
        return weeks.flatMap { week in
            days.compactMap { day -> DatedChange? in
                let overrides = program.overrides(week: week, dayKey: day.dayKey)
                let changes = overrides.flatMap(\.changes)
                guard !changes.isEmpty else { return nil }
                // The newest AI adjustment says why; the lifter's own carries no reason.
                let source = overrides.last { $0.proposalID != nil }?.proposalID.flatMap { proposal(id: $0) }
                return DatedChange(
                    week: week, dayKey: day.dayKey, name: day.name,
                    plannedOn: day.weekday.map { calendar.date(week: week, weekday: $0) },
                    kind: DatedChange.kind(of: changes), summary: DatedChange.summary(of: changes, in: day),
                    reason: source?.reason, author: source?.authorName)
            }
        }
    }

    /// The program's dated changes in the weeks a date span touches.
    public func datedChanges(in program: Program, from start: Date, to end: Date) -> [DatedChange] {
        guard let calendar = program.calendar else { return [] }
        let first = max(1, calendar.week(of: start))
        let last = min(calendar.weeks, calendar.week(of: end))
        guard first <= last else { return [] }
        return datedChanges(in: program, weeks: first...last)
    }

    private func proposal(id: String) -> Proposal? {
        var descriptor = FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }
}
