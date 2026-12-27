import Contracts
import DesignSystem
import Store

/// What each trophy in a trophy case is called and drawn with: an SF Symbol on a plate, never gold.
extension ChallengeText {
    /// The case's order: trophies for showing up first, which anyone can earn,
    /// then wins, so it reads the same for everyone.
    static let trophyOrder: [TrophyKind] = [
        .planKept, .weekTogether, .goalReached, .milesGoalReached, .weekWon, .duelWon, .leagueWeek, .seasonChampion,
        .milesWon, .milesRaceWon, .cardioWon, .ballWon, .bingoWon, .matchWon, .sunKept, .relayFinished, .pushUpsWon,
        .mostRepsWon,
        .deckWon, .hangWon, .fastestMileWon, .firstMilesWon, .planWon, .bestsWon, .rematchWon,
    ]

    static func trophyName(_ kind: TrophyKind) -> String {
        switch kind {
        case .weekWon: "Tug of war won"
        case .duelWon: "Raise the bar won"
        case .leagueWeek: "12-week race week won"
        case .seasonChampion: "Season champion"
        case .goalReached: "Goal reached"
        case .rematchWon: "Rematch won"
        case .milesWon: "\(ChallengeArrival.distanceTitle) challenge won"
        case .milesGoalReached: "\(ChallengeArrival.distanceTitle) goal reached"
        case .milesRaceWon: "4-week race won"
        case .cardioWon: "All cardio challenge won"
        case .planKept: "Plan kept"
        case .weekTogether: "Kept together"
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

    /// Showing up is blue, a race on workouts red, and one on miles or cardio green; the older kinds keep the rest.
    static func trophyColor(_ kind: TrophyKind) -> PlateColor {
        switch kind {
        case .planKept, .weekTogether: .blue
        case .weekWon, .leagueWeek: .red
        case .milesWon, .milesRaceWon, .milesGoalReached, .cardioWon: .green
        case .duelWon: .purple
        case .seasonChampion: .white
        case .goalReached: .teal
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
        case .leagueWeek: "medal"
        case .seasonChampion: "crown"
        case .goalReached: "flag.checkered"
        case .rematchWon: "rosette"
        case .milesWon: "figure.run"
        case .milesGoalReached: "point.topleft.down.to.point.bottomright.curvepath"
        case .milesRaceWon: "flag.pattern.checkered"
        case .cardioWon: "figure.mixed.cardio"
        case .planKept: "checkmark.seal"
        case .weekTogether: "person.2"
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
