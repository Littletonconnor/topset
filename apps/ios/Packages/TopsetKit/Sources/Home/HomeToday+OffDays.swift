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

    /// The next session from a moment on, as the week's rest and moved days leave it.
    static func upNext(_ days: [ProgramDay], calendar: ProgramCalendar, log: ProgramLog, at moment: Moment) -> Next? {
        calendar.upNext(days, log: log, from: moment.now, changes: moment.changes)
            .map { Next(day: $0.day, date: $0.date) }
    }
}
