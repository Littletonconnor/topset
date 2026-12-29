import Foundation

/// What a month's days show, worked out when its workouts or the programs change and kept until then, so opening a day
/// or scrolling the month counts nothing again.
struct MonthDays {
    /// Workouts finished on each day, by `localDate` key.
    var trained: [String: Int] = [:]
    /// The days a workout was taken off, moved or made lighter.
    var off = OffDays(in: DateInterval())
    /// The days still to come that the running program plans.
    var planned: Set<String> = []
    /// What the month's count is measured against.
    var when = MonthSummary.When.ahead(planned: 0, weekly: 0)
}
