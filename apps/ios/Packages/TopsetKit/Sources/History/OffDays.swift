import Foundation
import Store

/// A month's changed program days, dated: rest days and moved days on the
/// day they were planned, a lighter day on the day it ran. History lists
/// them under the calendar and rings the days that were taken off.
struct OffDays: Equatable {
    struct Row: Equatable, Identifiable {
        let id: String
        /// The date the row is filed under.
        let date: Date
        /// "Upper B".
        let name: String
        /// "Rest day", "Moved to Sat, Dec 19", "Lighter day".
        let summary: String
        /// "Claude: Sick, resting Thursday", or nil for the lifter's own change.
        let reason: String?
    }

    let rows: [Row]
    /// `localDate` keys of the days a session was taken off: rest days, and
    /// the day a moved session left.
    let restKeys: Set<String>

    init(_ changes: [DatedChange] = [], in interval: DateInterval) {
        rows =
            changes
            .compactMap { change -> Row? in
                guard let date = change.plannedOn ?? change.runsOn, interval.contains(date) else { return nil }
                return Row(
                    id: change.id, date: date, name: change.name, summary: change.summary, reason: change.reasonLine)
            }
            .sorted { $0.date < $1.date }
        restKeys = Set(
            changes.compactMap { change in
                switch change.kind {
                case .rest, .moved: change.plannedOn.map { LocalDate.string(for: $0) }
                case .changed: nil
                }
            })
    }
}
