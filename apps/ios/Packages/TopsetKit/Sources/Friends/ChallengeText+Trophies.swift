import Contracts

/// What each trophy in a trophy case is called and drawn with: an SF Symbol in ink, never gold.
extension ChallengeText {
    static func trophyName(_ kind: TrophyKind) -> String {
        switch kind {
        case .weekWon: "Week won"
        case .duelWon: "Duel won"
        case .leagueWeek: "League week"
        case .seasonChampion: "Season champion"
        case .goalReached: "Goal reached"
        case .rematchWon: "Rematch won"
        case .milesWon: "Miles won"
        case .milesGoalReached: "Miles goal reached"
        case .milesRaceWon: "Miles race won"
        }
    }

    static func trophySymbol(_ kind: TrophyKind) -> String {
        switch kind {
        case .weekWon: "calendar"
        case .duelWon: "figure.strengthtraining.traditional"
        case .leagueWeek: "list.number"
        case .seasonChampion: "crown"
        case .goalReached: "flag.checkered"
        case .rematchWon: "arrow.triangle.2.circlepath"
        case .milesWon: "figure.run"
        case .milesGoalReached: "map"
        case .milesRaceWon: "flag.pattern.checkered"
        }
    }
}
