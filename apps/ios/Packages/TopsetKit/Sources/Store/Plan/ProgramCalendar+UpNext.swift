import Contracts
import Foundation

extension ProgramCalendar {
    /// The next session from a date on, with rest days passed over and moved
    /// days on their new date: the plan's next day, or a day moved earlier
    /// than it, whichever comes first. Today, Train, a program's page and the
    /// widgets all ask this, so they never name different days.
    /// - Parameter changes: the program's dated changes from the date's week on.
    public func upNext(
        _ days: [ProgramDay], log: ProgramLog, from date: Date, changes: [DatedChange]
    ) -> (day: ProgramDay, date: Date)? {
        let start = startOfDay(date)
        var from = start
        var planned: (day: ProgramDay, date: Date)?
        // A week holds at most seven rest days to pass over.
        for _ in 0..<8 {
            guard let found = upNext(days, log: log, from: from) else { break }
            let week = self.week(of: found.date)
            let change = changes.first { $0.week == week && $0.dayKey == found.day.dayKey }
            switch change?.kind {
            case .moved(let to) where to >= start: planned = (found.day, to)
            case .rest, .moved: break
            case .changed, nil: planned = found
            }
            guard planned == nil else { break }
            from = calendar.date(byAdding: .day, value: 1, to: found.date) ?? found.date
        }
        let movedIn = changes.compactMap { change -> (day: ProgramDay, date: Date)? in
            guard case .moved(let to) = change.kind, to >= start,
                let day = days.first(where: { $0.dayKey == change.dayKey }),
                done(week: change.week, days: days, log: log)[day.dayKey] == nil
            else { return nil }
            return (day, to)
        }
        return ([planned].compactMap { $0 } + movedIn).min { $0.date < $1.date }
    }
}
