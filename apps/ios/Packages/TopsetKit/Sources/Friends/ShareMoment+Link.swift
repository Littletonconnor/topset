import DesignSystem
import Store
import SwiftUI
import Training

/// A workout or PR as a link: what Messages shows for it, and its title there.
extension ShareMoment {
    /// "Connor finished Lower", or "Connor hit a Back Squat PR", as the page's own title says it.
    func linkTitle(from name: String) -> String {
        switch self {
        case .workout(let workout): return String(localized: "\(name) finished \(workout.name)")
        case .best(let best):
            let startsWithVowel = best.name.first.map { "aeiou".contains($0.lowercased()) } ?? false
            return startsWithVowel
                ? String(localized: "\(name) hit an \(best.name) PR")
                : String(localized: "\(name) hit a \(best.name) PR")
        }
    }

    /// The picture: a workout's lifts on the floor, or a PR on the bar it was lifted on. With weights hidden a PR
    /// shows the lifter instead, because the plates would say the weight.
    /// - Parameter gym: what plates the lifter loads; nil leaves the bar out.
    func linkScene(weights: Bool, gym: GymInput?) -> LinkScene {
        switch self {
        case .workout(let workout):
            return .workout(
                name: workout.name, tally: workout.tally,
                lifts: workout.lines.prefix(WorkoutFloor.most).map { .init($0.exerciseID, sets: $0.sets) })
        case .best(let best):
            guard let figure = best.line(weights: weights) else {
                return .lift(exerciseID: best.exerciseID, title: best.name, detail: String(localized: "New PR"))
            }
            let lift = String(localized: "\(best.name) PR")
            guard let gym,
                case .bar(let plates) = LiftLoad.forSet(
                    Catalog.exercise(best.exerciseID), loadLb: best.loadLb, gym: gym)
            else { return .lift(exerciseID: best.exerciseID, title: figure, detail: lift) }
            return .bar(
                figure: figure, lift: lift,
                plates: plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) })
        }
    }
}
