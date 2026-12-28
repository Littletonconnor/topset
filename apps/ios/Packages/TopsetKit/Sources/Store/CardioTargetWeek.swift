import Foundation
import SwiftData
import Training

/// This week's minutes towards the lifter's own cardio target, and a usual week's.
public struct CardioTargetWeek: Equatable, Sendable {
    /// Whole minutes of every kind of cardio since Monday.
    public var minutes: Int
    /// What the lifter usually does in a week; nil before any full week of cardio.
    public var usual: Int?
    /// Days left in the week, today included.
    public var daysLeft: Int

    public init(minutes: Int = 0, usual: Int? = nil, daysLeft: Int = 7) {
        self.minutes = minutes
        self.usual = usual
        self.daysLeft = daysLeft
    }

    /// The target in minutes, kept with their account; 0 for none.
    public static let key = "cardio.weeklyTarget"

    @MainActor
    public static func read(in context: ModelContext, now: Date = .now) -> CardioTargetWeek {
        let week = WeekDays(containing: now)
        let starts = (0...CardioTarget.weeksRead).reversed().compactMap {
            Calendar.iso.date(byAdding: .day, value: -7 * $0, to: week.interval.start)
        }
        guard let first = starts.first else { return CardioTargetWeek() }
        var seconds = [Double](repeating: 0, count: starts.count)
        for run in RunQuery.cardio(in: context, since: first) where run.startedAt < week.interval.end {
            guard let index = starts.lastIndex(where: { $0 <= run.startedAt }) else { continue }
            seconds[index] += run.seconds ?? 0
        }
        let done = (seconds.last ?? 0) / 60
        return CardioTargetWeek(
            minutes: Int(done.rounded()), usual: CardioTarget.usual(weeks: Array(seconds.dropLast())),
            daysLeft: week.days.count { $0.date >= Calendar.iso.startOfDay(for: now) })
    }
}
