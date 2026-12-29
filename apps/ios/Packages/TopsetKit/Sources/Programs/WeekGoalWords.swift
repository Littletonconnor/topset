import Foundation
import Store
import Training

/// The goals after a week in one line: one just hit, or how many are on pace.
struct WeekGoalWords: Equatable {
    let title: String
    /// The set done for a goal hit this week, or which lifts hit theirs.
    let hit: String?

    /// Nil while no goal has a set to judge it by.
    init?(_ week: WeeklyCheckIn, calendar: Calendar = .current) {
        guard week.goalsCounted > 0 else { return nil }
        let end = calendar.date(byAdding: .day, value: 1, to: week.lastDay) ?? week.lastDay
        let done = week.goals.filter { line in line.hitOn.map { $0 >= week.firstDay && $0 < end } ?? false }
        if let first = done.first {
            title =
                done.count == 1
                ? String(localized: "\(first.name) goal hit") : String(localized: "\(done.count) goals hit")
            hit = done.map { done.count == 1 ? CheckInText.set($0.goal) : $0.name }.formatted(.list(type: .and))
            return
        }
        hit = nil
        title = String(localized: "\(week.goalsOnPace) of \(week.goalsCounted) on pace")
    }
}
