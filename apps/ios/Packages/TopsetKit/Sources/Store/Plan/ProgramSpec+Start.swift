import Contracts
import Foundation

/// The days of a program laid on the lifter's week from the date it starts.
extension ProgramSpec {
    /// Its days in order on `weekdays`, the first on the first of them from `start` on: Monday, Tuesday,
    /// Thursday and Friday from a Wednesday puts day 1 on Thursday. A weekday too few leaves a day without one.
    public func linedUp(on weekdays: [Weekday], from start: Date, calendar: Calendar = .current) -> ProgramSpec {
        // Calendar weekdays run Sunday = 1 to Saturday = 7; `Weekday.number` Monday = 1 to Sunday = 7.
        let first = (calendar.component(.weekday, from: start) + 5) % 7 + 1
        let ordered = weekdays.sorted { ($0.number - first + 7) % 7 < ($1.number - first + 7) % 7 }
        var plan = self
        for index in plan.days.indices {
            plan.days[index].weekday = ordered.indices.contains(index) ? ordered[index] : nil
        }
        return plan
    }
}
