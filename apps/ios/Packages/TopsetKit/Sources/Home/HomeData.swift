import Contracts
import Foundation
import Store
import Training

/// What Today reads of the log to draw the week, worked out once when the log
/// changes and kept in state, so `body` only reads.
nonisolated struct HomeData: Equatable, Sendable {
    struct Program: Equatable, Sendable {
        let week: Int
        let weeks: Int
        /// The week after a long break: two sets of each lift.
        var isEasy = false
        /// The day the program begins, while that is still ahead.
        var startsOn: Date?
    }

    var now = Date.now
    /// "2026-12-14" for each day lifted in the last 12 weeks.
    var liftedOn: Set<String> = []
    /// The days of those with cardio and no lift, which fill none of the program's days.
    var cardioOnly: Set<String> = []
    /// Weekdays the program trains, 1 for Monday.
    var plannedWeekdays: Set<Int> = []
    /// A program on any days: this program week's days done, in order, and the days left in it.
    var anyDays: AnyDaysWeek?
    var workouts = 0
    /// Those logged in Topset, not brought in from another app or Apple Health.
    var loggedHere = 0
    var program: Program?
}

/// This program week of a program on any days: how many of its days are done,
/// of how many, and how many days are left in the week, today included.
nonisolated struct AnyDaysWeek: Equatable, Sendable {
    let done: Int
    let of: Int
    let daysLeft: Int
}
