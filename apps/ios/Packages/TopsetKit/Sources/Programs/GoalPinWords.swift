import DesignSystem
import Foundation
import Store
import Training

/// A program's goals as pins: the weight now, how far it is to the goal, and what went on lately in gold.
@MainActor
enum GoalPinWords {
    /// - Parameter gains: the lifts that went up this week, whose last plates are gold.
    static func pins(_ goals: [WeeklyCheckIn.GoalLine], gains: [WeeklyCheckIn.LiftResult]) -> [GoalPins.Pin] {
        goals.compactMap { line in
            guard let progress = line.progress else { return nil }
            let gain = gains.first { $0.exerciseID == line.exerciseID }
            return GoalPins.Pin(
                id: line.goalID, name: Catalog.shortName(line.exerciseID), weight: loadText(progress.now.loadLb),
                share: progress.share, added: gain.map { added($0, to: progress) } ?? 0, note: note(progress))
        }
    }

    /// The whole program's: gold is everything added since it started.
    static func pins(_ results: [WeeklyCheckIn.LiftResult]) -> [GoalPins.Pin] {
        results.compactMap { result in
            guard let goal = result.goal else { return nil }
            return GoalPins.Pin(
                id: result.id, name: Catalog.shortName(result.exerciseID), weight: loadText(result.now.loadLb),
                share: goal.share, added: goal.share, note: outcome(goal))
        }
    }

    static func pins(_ goals: [ProgramGoal]) -> [GoalPins.Pin] {
        goals.compactMap { goal in
            guard let progress = goal.progress else { return nil }
            return GoalPins.Pin(
                id: goal.id, name: Catalog.shortName(goal.exerciseID), weight: loadText(progress.now.loadLb),
                share: progress.share, added: 0)
        }
    }

    /// How much of the way to the goal a gain was. Any gain counts, however small.
    static func added(_ gain: WeeklyCheckIn.LiftResult, to goal: BlockGoalProgress) -> Double {
        let least = 0.01
        guard goal.share < 1, goal.toGoLb > 0 else { return least }
        let climb = goal.toGoLb / (1 - goal.share)
        return min(max((gain.now.loadLb - gain.start.loadLb) / climb, least), max(goal.share, least))
    }

    /// "10 lb to go", "Behind" or "Hit".
    static func note(_ goal: BlockGoalProgress) -> String {
        switch goal.status {
        case .reached, .behind, .flat: GoalText.status(goal.status)
        case .ahead, .onPace: GoalText.left(goal, hitOn: nil)
        }
    }

    /// "Hit", or "5 lb short".
    static func outcome(_ goal: BlockGoalProgress) -> String {
        goal.status == .reached
            ? String(localized: "Hit") : String(localized: "\(loadLabel(goal.toGoLb)) short")
    }
}
