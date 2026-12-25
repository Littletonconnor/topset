import Contracts
import Foundation

/// What each bingo square is called and drawn with.
extension BingoSquare {
    /// "A workout", "30 min of cardio", "Walk 2 mi".
    var title: String {
        switch self {
        case .workout: String(localized: "A workout")
        case .cardio30: String(localized: "30 min of cardio")
        case .newBest: String(localized: "A new best")
        case .twoMiles: String(localized: "Walk or run \(FriendsText.distance(2 * 1609.344))")
        case .twoInThree: String(localized: "Two workouts in 3 days")
        case .before9: String(localized: "Train before 9")
        case .newExercise: String(localized: "A new exercise")
        case .weekend: String(localized: "Train on a weekend")
        case .backToBack: String(localized: "Two days in a row")
        case .cardioTwice: String(localized: "Cardio on two days")
        case .sets15: String(localized: "15 sets in a workout")
        case .threeWorkouts: String(localized: "Three workouts")
        case .after6: String(localized: "Train after 6 PM")
        }
    }

    /// The exercise whose drawing stands for it.
    var exerciseID: String {
        switch self {
        case .workout: "back-squat"
        case .cardio30: "stationary-bike"
        case .newBest: "deadlift"
        case .twoMiles: "walk"
        case .twoInThree: "pull-up"
        case .before9: "jumping-jack"
        case .newExercise: "turkish-get-up"
        case .weekend: "dumbbell-curl"
        case .backToBack: "push-up"
        case .cardioTwice: "outdoor-run"
        case .sets15: "barbell-bench-press"
        case .threeWorkouts: "overhead-press"
        case .after6: "barbell-row"
        }
    }

    /// Cardio is what ticks it, so that is what its button starts.
    var isCardio: Bool { [.cardio30, .twoMiles, .cardioTwice].contains(self) }
}

extension Race {
    /// The quickest way to a row is cardio: what bingo's button starts.
    var bingoWantsCardio: Bool {
        guard kind == .bingo, game.card.count == 9 else { return false }
        let ticked = Set(me.play.squares)
        let closest = RacePlay.lines.min { one, other in
            one.count { !ticked.contains($0) } < other.count { !ticked.contains($0) }
        }
        return closest?.filter { !ticked.contains($0) }.contains { game.card[$0].isCardio } ?? false
    }
}
