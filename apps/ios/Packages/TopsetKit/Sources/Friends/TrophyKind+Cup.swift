import Contracts
import DesignSystem
import Foundation
import Store

/// The cup a challenge won stands for.
extension TrophyKind {
    /// Whether it is a challenge won. The rest are given along the way: a plan kept, a rematch and one week of a race.
    var isCup: Bool {
        switch self {
        case .planKept, .rematchWon, .leagueWeek: false
        default: true
        }
    }

    /// The challenge it was won at, by the name on its card, short enough for a shelf.
    var shortName: String {
        switch self {
        case .pushUpsWon: String(localized: "Push-ups")
        case .mostRepsWon: String(localized: "Most reps")
        case .hangWon: String(localized: "Dead hang")
        case .firstMilesWon: String(localized: "First there")
        case .seasonChampion: String(localized: "12-week race")
        case .milesRaceWon: String(localized: "4-week race")
        case .milesGoalReached: String(localized: "\(ChallengeArrival.distanceTitle) goal")
        case .weekTogether: String(localized: "Week together")
        case .goalReached: String(localized: "Goal reached")
        case .planWon: String(localized: "Finish your plan")
        case .bestsWon: String(localized: "Most new bests")
        case .planKept, .rematchWon, .leagueWeek: ChallengeText.trophyName(self)
        default: race.map { RaceText.name($0) } ?? ""
        }
    }

    /// The kind of challenge that gives it, to play again; nil for those that can't be started any more.
    var race: Race.Kind? {
        switch self {
        case .weekWon: .workouts
        case .duelWon: .lift
        case .milesWon: .distance
        case .cardioWon: .minutes
        case .ballWon: .ball
        case .bingoWon: .bingo
        case .sunKept: .sun
        case .relayFinished: .relay
        case .matchWon: .match
        case .pushUpsWon: .pushUps
        case .mostRepsWon: .mostReps
        case .deckWon: .deck
        case .hangWon: .hang
        case .fastestMileWon: .mile
        case .firstMilesWon: .firstMiles
        case .planKept, .rematchWon, .leagueWeek, .seasonChampion, .milesRaceWon, .milesGoalReached, .weekTogether,
            .goalReached, .planWon, .bestsWon:
            nil
        }
    }

    var mark: TrophyCup.Mark { .init(ChallengeText.trophySymbol(self), color: ChallengeText.trophyColor(self)) }
}
