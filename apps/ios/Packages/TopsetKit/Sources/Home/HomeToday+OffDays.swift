import Contracts
import Foundation
import Store

/// Off days on Home: a rest day or a moved day that the lifter or their AI
/// set for one week changes what today shows and when the next session is.
extension HomeToday {
    /// A moment Home is worked out for, with the program's dated changes
    /// from that week on, and what their log says to offer.
    struct Moment {
        let now: Date
        var changes: [DatedChange] = []
        /// The break the lifter is coming back from, when they are.
        var layoff: Layoff?
        /// The workout to offer again, for a lifter without a program.
        var again: NextAgain?
    }

    /// The next session from a date on, with rest days passed over and moved
    /// days on their new date: the plan's next day, or a day moved earlier
    /// than it, whichever comes first.
    static func upNext(_ days: [ProgramDay], calendar: ProgramCalendar, log: ProgramLog, at moment: Moment) -> Next? {
        let changes = moment.changes
        let start = calendar.startOfDay(moment.now)
        var from = start
        var planned: Next?
        // A week holds at most seven rest days to pass over.
        for _ in 0..<8 {
            guard let found = calendar.upNext(days, log: log, from: from) else { break }
            let week = calendar.week(of: found.date)
            let change = changes.first { $0.week == week && $0.dayKey == found.day.dayKey }
            if change?.kind == .rest {
                from = Calendar.current.date(byAdding: .day, value: 1, to: found.date) ?? found.date
                continue
            }
            if case .moved(let to) = change?.kind {
                planned = to >= start ? Next(day: found.day, date: to) : nil
                if planned == nil {
                    from = Calendar.current.date(byAdding: .day, value: 1, to: found.date) ?? found.date
                    continue
                }
            } else {
                planned = Next(day: found.day, date: found.date)
            }
            break
        }
        let movedIn = changes.compactMap { change -> Next? in
            guard case .moved(let to) = change.kind, to >= start,
                let day = days.first(where: { $0.dayKey == change.dayKey }),
                calendar.done(week: change.week, days: days, log: log)[day.dayKey] == nil
            else { return nil }
            return Next(day: day, date: to)
        }
        return ([planned].compactMap { $0 } + movedIn).min { $0.date < $1.date }
    }
}
