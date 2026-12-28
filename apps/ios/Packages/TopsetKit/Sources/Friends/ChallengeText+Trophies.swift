import Contracts
import DesignSystem
import Store

/// What each trophy in a trophy case is called and drawn with: an SF Symbol on a plate, never gold.
extension ChallengeText {
    /// The case's order: trophies for showing up first, which anyone can earn,
    /// then wins, so it reads the same for everyone.
    static let trophyOrder: [TrophyKind] = [
        .planKept, .weekWon, .duelWon, .milesWon, .cardioWon, .ballWon, .bingoWon, .matchWon, .sunKept,
        .relayFinished, .pushUpsWon, .mostRepsWon, .deckWon, .hangWon, .fastestMileWon, .firstMilesWon,
        .planWon, .bestsWon, .rematchWon,
    ]

    static func trophyName(_ kind: TrophyKind) -> String {
        switch kind {
        case .weekWon: "Tug of war won"
        case .duelWon: "Raise the bar won"
        case .rematchWon: "Rematch won"
        case .milesWon: "\(ChallengeArrival.distanceTitle) challenge won"
        case .cardioWon: "All cardio challenge won"
        case .planKept: "Plan kept"
        case .ballWon: "Pass the ball won"
        case .bingoWon: "Bingo won"
        case .sunKept: "Sun kept up"
        case .relayFinished: "Relay finished"
        case .matchWon: "Match me won"
        case .pushUpsWon: "Push-ups won"
        case .mostRepsWon: "Most reps won"
        case .deckWon: "Deck of cards won"
        case .hangWon: "Dead hang won"
        case .fastestMileWon: "Fastest mile won"
        case .firstMilesWon: "First to the flag"
        case .planWon: "Finish your plan won"
        case .bestsWon: "Most new bests won"
        }
    }

    /// Showing up is blue, a race on workouts red, and one on miles or cardio green.
    static func trophyColor(_ kind: TrophyKind) -> PlateColor {
        switch kind {
        case .planKept: .blue
        case .weekWon: .red
        case .milesWon, .cardioWon: .green
        case .duelWon: .purple
        case .rematchWon, .sunKept, .bestsWon: .yellow
        case .ballWon, .matchWon: .red
        case .bingoWon: .blue
        case .relayFinished, .fastestMileWon, .firstMilesWon: .green
        case .pushUpsWon, .deckWon, .planWon: .red
        case .mostRepsWon, .hangWon: .purple
        }
    }

    static func trophySymbol(_ kind: TrophyKind) -> String {
        switch kind {
        case .weekWon: "trophy"
        case .duelWon: "figure.strengthtraining.traditional"
        case .rematchWon: "rosette"
        case .milesWon: "figure.run"
        case .cardioWon: "figure.mixed.cardio"
        case .planKept: "checkmark.seal"
        case .ballWon: "figure.handball"
        case .bingoWon: "square.grid.3x3"
        case .sunKept: "sun.max"
        case .relayFinished: "arrow.triangle.swap"
        case .matchWon: "figure.strengthtraining.functional"
        case .pushUpsWon: "figure.core.training"
        case .mostRepsWon: "dumbbell"
        case .deckWon: "suit.spade"
        case .hangWon: "figure.climbing"
        case .fastestMileWon: "stopwatch"
        case .firstMilesWon: "flag.2.crossed"
        case .planWon: "checkmark.circle"
        case .bestsWon: "star"
        }
    }
}
