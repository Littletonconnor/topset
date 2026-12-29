import Foundation
import Store
import Training

/// A program's goals in words: three statuses and no more, what is left to
/// add, and what each choice asks for a week.
enum GoalText {
    /// "On pace", "Behind" or "Hit". Ahead is on pace, and a lift that has stopped climbing is behind.
    static func status(_ status: GoalStatus) -> String {
        switch status {
        case .reached: String(localized: "Hit")
        case .ahead, .onPace: String(localized: "On pace")
        case .behind, .flat: String(localized: "Behind")
        }
    }

    /// "1 hit, 2 on pace, 1 behind"; before a week is finished, the first goal and how many more there are.
    static func summary(_ goals: ProgramGoals) -> String {
        let tally = goals.tally
        if goals.weeksDone > 0, !tally.isEmpty { return summary(tally) }
        let set = goals.goals.filter { $0.current != nil }
        guard let first = set.first, let goal = first.current else {
            return goals.goals.contains { $0.offer != nil }
                ? String(localized: "A set to hit on each big lift") : String(localized: "Set after your first workout")
        }
        let lift = "\(first.name) \(CheckInText.set(goal))"
        return set.count == 1 ? lift : String(localized: "\(lift), and \(set.count - 1) more")
    }

    static func summary(_ tally: ProgramGoals.Tally) -> String {
        [
            tally.hit > 0 ? String(localized: "\(tally.hit) hit") : nil,
            tally.onPace > 0 ? String(localized: "\(tally.onPace) on pace") : nil,
            tally.behind > 0 ? String(localized: "\(tally.behind) behind") : nil,
        ].compactMap(\.self).joined(separator: ", ")
    }

    /// "Add 5 lb a week", or "Add 5 lb by then" for a climb too small to split into weeks.
    static func climb(to goal: GoalSet, from offer: ProgramGoal.Offer) -> String {
        let climb = max(0, goal.loadLb - offer.start.loadLb)
        let weekly = climb / Double(max(1, offer.weeks))
        return WeightUnit.current.fromPounds(weekly) >= 1
            ? String(localized: "Add \(loadLabel(weekly, whole: true)) a week")
            : String(localized: "Add \(loadLabel(climb)) by then")
    }

    /// "Squat" for Back Squat, so four stand side by side.
    static func short(_ exerciseID: String) -> String {
        switch exerciseID {
        case "back-squat": return String(localized: "Squat")
        case "barbell-bench-press": return String(localized: "Bench")
        case "overhead-press": return String(localized: "Overhead")
        default:
            let name = Catalog.name(exerciseID)
            return ["Barbell ", "Dumbbell ", "Machine ", "Cable "].first(where: name.hasPrefix)
                .map { String(name.dropFirst($0.count)) } ?? name
        }
    }

    /// "January 3".
    static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.wide).day()) }

    /// "10 lb to go", or the day it was hit.
    static func left(_ progress: BlockGoalProgress, hitOn: Date?) -> String {
        progress.status == .reached
            ? hitOn.map(day) ?? "" : String(localized: "\(loadLabel(progress.toGoLb)) to go")
    }
}
