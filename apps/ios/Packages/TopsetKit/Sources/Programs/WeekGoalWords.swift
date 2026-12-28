import Foundation
import Store
import Training

/// The goals after a week in one row: one just hit, or how many are on pace and which is not.
struct WeekGoalWords: Equatable {
    let title: String
    let detail: String

    /// Nil while no goal has a set to judge it by.
    init?(_ week: WeeklyCheckIn, calendar: Calendar = .current) {
        guard week.goalsCounted > 0 else { return nil }
        let end = calendar.date(byAdding: .day, value: 1, to: week.lastDay) ?? week.lastDay
        let hit = week.goals.filter { line in line.hitOn.map { $0 >= week.firstDay && $0 < end } ?? false }
        if let first = hit.first {
            title =
                hit.count == 1
                ? String(localized: "\(first.name) goal hit") : String(localized: "\(hit.count) goals hit")
            let sets = hit.map { hit.count == 1 ? CheckInText.set($0.goal) : $0.name }.formatted(.list(type: .and))
            detail = week.isLatest ? String(localized: "\(sets). Set the next one.") : sets
            return
        }
        title = String(localized: "\(week.goalsOnPace) of \(week.goalsCounted) on pace")
        let behind = week.goals.filter { $0.progress?.status == .behind || $0.progress?.status == .flat }
        switch behind.count {
        case 0:
            let next = week.goals.filter { $0.progress?.status != .reached }
                .min { ($0.progress?.toGoLb ?? .infinity) < ($1.progress?.toGoLb ?? .infinity) }
            detail =
                next.flatMap { line in line.progress.map { (line, $0) } }.map { line, progress in
                    String(localized: "\(line.name) has \(loadLabel(progress.toGoLb)) to go")
                } ?? String(localized: "Every goal hit")
        case 1: detail = String(localized: "\(behind[0].name) is behind")
        case 2: detail = String(localized: "\(behind[0].name) and \(behind[1].name) are behind")
        default: detail = String(localized: "\(behind.count) are behind")
        }
    }
}
