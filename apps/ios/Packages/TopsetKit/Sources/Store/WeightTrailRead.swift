import Contracts
import Foundation
import SwiftData
import Training

/// How a weight goal is going, from the weigh-ins since it started: each
/// week's average, the line they should follow to the flag, and the pace.
public struct WeightTrailRead: Hashable, Sendable {
    /// One week's average, and when in the goal it was, in weeks.
    public struct Week: Hashable, Sendable {
        public var at: Double
        public var averageLb: Double
    }

    public let goal: WeightGoal
    /// Oldest first; the weight it started from until there is a week to show.
    public let weeks: [Week]
    /// Nil until there are enough weigh-ins to tell.
    public let pace: BodyPace?
    /// How many weeks the pace is read over.
    public let paceWeeks: Int
    /// The line's weight on the first day.
    let baseLb: Double
    /// The last weigh-in is recent enough to act on.
    private let isFresh: Bool

    /// A weigh-in older than this says nothing about how the lifter eats now.
    private static let freshDays = 10

    /// - Parameter days: weigh-ins, one a day, in any order.
    public init(_ goal: WeightGoal, days: [BodyQuery.Day], at date: Date = .now) {
        self.goal = goal
        let start = goal.startedOn
        let since = days.filter {
            $0.localDate >= start && LocalDay.daysBetween(start, $0.localDate) < WeightGoal.weeks * 7
        }
        let target = goal.target
        let weeks = Self.averages(since, from: start)
        // The first week moves with food and water, so once a second is in the line runs through that one.
        baseLb = weeks.first { $0.at >= 1 }.map { $0.averageLb - target.aim * $0.at } ?? goal.startLb
        self.weeks = weeks.isEmpty ? [Week(at: 0, averageLb: goal.startLb)] : weeks
        pace = BodyPace.of(
            since.map { BodyEntry(localDate: $0.localDate, value: $0.value) }, since: start, target: target)
        let last = since.map(\.localDate).max() ?? start
        let settled = LocalDay.daysBetween(start, last) - BodyPace.settleDays + 1
        paceWeeks = max(1, Int((Double(min(BodyPace.paceDays, settled)) / 7).rounded()))
        isFresh = LocalDay.daysBetween(last, LocalDate.string(for: date)) <= Self.freshDays
    }

    /// The lifter's own goal, read from this phone; nil without one.
    public static func current(
        in context: ModelContext, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> WeightTrailRead? {
        WeightGoal.read(defaults).map { goal in
            WeightTrailRead(goal, days: BodyQuery.weighIns(since: goal.startedAt, before: date, in: context), at: date)
        }
    }

    /// The weight to be at, `week` weeks in.
    public func line(_ week: Double) -> Double { baseLb + goal.target.aim * week }

    public var flagLb: Double { line(Double(WeightGoal.weeks)) }

    /// How far either side of the line still counts as on the trail: the size
    /// of a normal week's swing.
    public var reachLb: Double { max(1, goal.startLb * 0.0075) }

    public var isOnTrail: Bool {
        guard let now = weeks.last else { return false }
        return abs(now.averageLb - line(now.at)) <= reachLb
    }

    /// The pace is off and there is something to do about it.
    public var isOff: Bool { isFresh && pace.map { $0.verdict != .on } ?? false }

    /// What Today asks: whether to bring up a pace that is off, or the end of the twelve weeks.
    public func asks(at date: Date = .now) -> Bool {
        goal.isDone(at: date) || (isOff && !goal.isQuiet(at: date))
    }

    private static func averages(_ days: [BodyQuery.Day], from start: String) -> [Week] {
        let byWeek = Dictionary(grouping: days) { LocalDay.daysBetween(start, $0.localDate) / 7 }
        return byWeek.sorted { $0.key < $1.key }.map { _, days in
            let count = Double(days.count)
            let at = days.map { Double(LocalDay.daysBetween(start, $0.localDate)) }.reduce(0, +) / count / 7
            return Week(at: at, averageLb: days.map(\.value).reduce(0, +) / count)
        }
    }
}
