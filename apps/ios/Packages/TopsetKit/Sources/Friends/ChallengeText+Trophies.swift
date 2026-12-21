import Contracts

/// What each trophy in a trophy case is called and drawn with: an SF Symbol in ink, never gold.
extension ChallengeText {
    /// The case's order: trophies for showing up first, which anyone can earn,
    /// then wins, so it reads the same for everyone.
    static let trophyOrder: [TrophyKind] = [
        .planKept, .weekTogether, .goalReached, .milesGoalReached, .weekWon, .duelWon, .leagueWeek, .seasonChampion,
        .milesWon,
        .milesRaceWon, .rematchWon,
    ]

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
        case .planKept: "Plan kept"
        case .weekTogether: "Kept together"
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
        case .planKept: "checkmark.seal"
        case .weekTogether: "person.2"
        }
    }
}
