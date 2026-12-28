import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// How far to my target? One goal: what is left as the number, how far it
/// has come since it was set, and the plates still to go on. Gold once reached.
/// A tap opens where the goal is set: the program's goals, or Body.
struct GoalWidget: View {
    let goal: GoalProgress?
    let hasProgram: Bool
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        PictureCard(height: 164, aside: 178) {
            if let goal {
                PictureWords(Self.label(goal), Self.figures(goal), detail: Self.detail(goal), isNews: goal.reached)
            } else {
                PictureAsk(
                    hasProgram
                        ? String(localized: "Pick a set to reach on each main lift")
                        : String(localized: "Choose which way your weight should go"),
                    button: String(localized: "Set a goal"), action: { onRoute(hasProgram ? .goals : .body) })
            }
        } picture: {
            GoalPicture(goal: goal)
        }
        .contentShape(.rect)
        .onTapGesture { if let goal { onRoute(Self.route(goal)) } }
    }

    /// Where the goal can be changed; a max of the lifter's own opens its lift.
    static func route(_ goal: GoalProgress) -> HomeRoute {
        switch goal.source {
        case .program: .goals
        case .weight: .body
        case .own: goal.exerciseID.map { .exercise(id: $0) } ?? .body
        }
    }

    /// "Goal · Deadlift 315 lb × 5", and "Goal reached" on gold.
    static func label(_ goal: GoalProgress) -> String {
        if goal.reached { return String(localized: "Goal reached") }
        return goal.currentLb == nil
            ? String(localized: "Goal · \(goal.name)") : String(localized: "Goal · \(title(goal))")
    }

    /// "19 lb to go"; the target itself once reached, or before there is a number to compare.
    static func figures(_ goal: GoalProgress) -> [PictureWords.Figure] {
        let unit = WeightUnit.current.symbol
        guard !goal.reached, let left = toGo(goal), WeightUnit.current.fromPounds(left).rounded() >= 1 else {
            let reps = goal.reps.map { " × \($0)" } ?? ""
            return [.init(loadText(goal.targetLb, whole: true), unit + reps)]
        }
        return [.init(loadText(left, whole: true), String(localized: "\(unit) to go"))]
    }

    /// "Up 25 lb since Oct 3", the lift once its goal is reached, or what to log first.
    static func detail(_ goal: GoalProgress) -> String? {
        if goal.reached { return goal.name }
        guard goal.currentLb != nil else { return verdict(goal).words }
        guard let change = goal.change, WeightUnit.current.fromPounds(abs(change.pounds)).rounded() >= 1 else {
            return nil
        }
        let amount = loadLabel(abs(change.pounds), whole: true)
        let day = change.since.formatted(.dateTime.month(.abbreviated).day())
        return change.pounds > 0
            ? String(localized: "Up \(amount) since \(day)") : String(localized: "Down \(amount) since \(day)")
    }

    /// "Deadlift 315 lb × 5", in the lifter's unit.
    static func title(_ goal: GoalProgress) -> String {
        "\(goal.name) \(loadLabel(goal.targetLb, whole: true))" + (goal.reps.map { " × \($0)" } ?? "")
    }

    /// "19 lb to go"; before there is a number, what to log first.
    static func verdict(_ goal: GoalProgress) -> Verdict {
        if goal.reached { return .up(String(localized: "Reached")) }
        guard let left = toGo(goal) else {
            return .neutral(
                goal.isBodyweight
                    ? String(localized: "Weigh in to see how far") : String(localized: "Log a heavy set to see how far")
            )
        }
        return .neutral(String(localized: "\(loadLabel(left, whole: true)) to go"))
    }

    /// Pounds left, whichever way a body weight has to go.
    private static func toGo(_ goal: GoalProgress) -> Double? {
        goal.currentLb.map { goal.isBodyweight ? abs(goal.targetLb - $0) : max(0, goal.targetLb - $0) }
    }
}

/// The goal as the weight it is: the bar with the plates still to go on, a
/// dumbbell, a kettlebell or a stack at the target, a scale for body weight,
/// and the lifter for any other lift.
private struct GoalPicture: View {
    let goal: GoalProgress?

    var body: some View {
        if let goal {
            if goal.isBodyweight {
                let unit = WeightUnit.current
                WeightDial(
                    now: (goal.reached ? goal.targetLb : goal.currentLb).map { unit.fromPounds($0) },
                    from: unit.fromPounds(goal.targetLb))
            } else {
                lift(goal)
            }
        } else {
            bar(now: [], toGo: [])
        }
    }

    @ViewBuilder
    private func lift(_ goal: GoalProgress) -> some View {
        let id = goal.exerciseID ?? ""
        let exercise = Catalog.exercise(id)
        if exercise?.usesStraightBar == true {
            let now = goal.reached ? goal.targetLb : min(goal.currentLb ?? 0, goal.targetLb)
            bar(
                now: NearestPlates.side(now), toGo: NearestPlates.toGo(from: now, to: goal.targetLb),
                isReached: goal.reached)
        } else {
            other(LiftLoad(exercise, loadLb: goal.targetLb, gym: WeightUnit.current.standardGym), id: id)
        }
    }

    @ViewBuilder
    private func other(_ load: LiftLoad, id: String) -> some View {
        switch load {
        case .dumbbell(let label): weight(GymWeight(.dumbbell, label: label))
        case .kettlebell(let label): weight(GymWeight(.kettlebell, label: label))
        case .stack(let label, let share): weight(GymWeight(.stack, label: label, share: share))
        case .ball(let label): weight(GymWeight(.ball, label: label))
        case .bar, .plates, .lifter: ExerciseIcon(id, size: 132).padding(Space.s4)
        }
    }

    private func weight(_ picture: GymWeight) -> some View {
        picture.frame(width: 150, height: 132).padding(Space.s4)
    }

    private func bar(now: [Double], toGo: [Double], isReached: Bool = false) -> some View {
        let isMetric = WeightUnit.current == .kilograms
        return GoalBar(
            now: now.map { WeightPlate($0, metric: isMetric) }, toGo: toGo.map { WeightPlate($0, metric: isMetric) },
            isReached: isReached, leading: Space.s2
        )
        .frame(width: 198, height: 164)
    }
}
