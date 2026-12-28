import Contracts
import Foundation
import Store
import Training

/// The goal Today shows. Goals are set in two places, the program and Body;
/// the card only shows the next one to reach.
nonisolated extension HomeData {
    /// The running program's closest goal, then Body's weight goal, then one
    /// the lifter took from their AI. One already reached shows once nothing is left to chase.
    static func goal(_ inputs: Inputs, lifts: [String: Lift], bodyweights: [BodyEntry]) -> GoalProgress? {
        let goals = inputs.goals.filter { $0.status != .removed }
        let program = goals.filter { $0.isBlockGoal && $0.programID == inputs.program?.id }.onePerLift()
            .compactMap { programGoal($0, lift: $0.exerciseID.flatMap { lifts[$0] }) }
            .sorted { $0.left < $1.left }
        let weight = inputs.weightGoal.map(weightGoal)
        // Body's goal is the one for body weight once there is one.
        let own = goals.filter { !$0.isBlockGoal && ($0.exerciseID != nil || weight == nil) }
            .map { ownGoal($0, lift: $0.exerciseID.flatMap { lifts[$0] }, bodyweights: bodyweights) }
        let all = program + [weight].compactMap(\.self) + own
        return all.first { !$0.reached } ?? all.first
    }

    /// "Deadlift 315 × 5", against what the lift's max is worth at those reps.
    private static func programGoal(_ goal: LifterGoal, lift: Lift?) -> GoalProgress? {
        guard let id = goal.exerciseID, let reps = goal.reps, let exercise = Catalog.exercise(id) else { return nil }
        let step = Loads.step(for: exercise.loadingType)
        func worth(_ maxLb: Double) -> Double { BlockGoals.setAt(maxLb, reps: reps, stepLb: step).loadLb }
        let now = lift.map { worth($0.e1rmLb) }
        let line = lift.map(line)?.map { GoalProgress.Point(date: $0.date, pounds: worth($0.pounds)) }
        return GoalProgress(
            source: .program, name: exercise.name, currentLb: now, targetLb: goal.loadLb,
            reached: goal.status == .reached || (now ?? 0) >= goal.loadLb, exerciseID: id, reps: reps,
            change: GoalProgress.change(line ?? [], since: goal.createdAt))
    }

    private static func weightGoal(_ read: WeightTrailRead) -> GoalProgress {
        let now = read.weeks.last?.averageLb ?? read.goal.startLb
        let moved = GoalProgress.Change(pounds: now - read.goal.startLb, since: read.goal.startedAt)
        let reached =
            switch read.goal.direction {
            case .gain: now >= read.flagLb
            case .lose: now <= read.flagLb
            // Holding is never over before its twelve weeks are.
            case .hold: false
            }
        return GoalProgress(
            source: .weight, name: String(localized: "Body weight"), currentLb: now, targetLb: read.flagLb,
            reached: reached, change: moved)
    }

    private static func ownGoal(_ goal: LifterGoal, lift: Lift?, bodyweights: [BodyEntry]) -> GoalProgress {
        // The 7-day average, as Body leads with, never one morning's weigh-in.
        let weighed: [GoalProgress.Point] = bodyweights.indices.compactMap { index in
            guard let date = LocalDate.date(from: bodyweights[index].localDate),
                let average = BodyTrend.average7d(sorted: bodyweights[...index])
            else { return nil }
            return GoalProgress.Point(date: date, pounds: average)
        }
        let isLift = goal.exerciseID != nil
        let now = isLift ? lift?.e1rmLb : weighed.last?.pounds
        return GoalProgress(
            source: .own, name: goal.exerciseID.map(Catalog.name) ?? String(localized: "Body weight"), currentLb: now,
            targetLb: goal.loadLb, reached: goal.status == .reached || (isLift && (now ?? 0) >= goal.loadLb),
            exerciseID: goal.exerciseID,
            change: GoalProgress.change(isLift ? lift.map(line) ?? [] : weighed, since: goal.createdAt))
    }

    private static func line(_ lift: Lift) -> [GoalProgress.Point] {
        zip(lift.trendDates, lift.trend).map { GoalProgress.Point(date: $0, pounds: $1) }
    }
}
