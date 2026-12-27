import Foundation

/// What a challenge can win: packages/schema/src/challengeParts.ts.
public enum TrophyKind: String, Codable, Hashable, Sendable, CaseIterable {
    case weekWon = "week_won"
    case duelWon = "duel_won"
    case leagueWeek = "league_week"
    case seasonChampion = "season_champion"
    case goalReached = "goal_reached"
    case rematchWon = "rematch_won"
    case milesWon = "miles_won"
    case milesGoalReached = "miles_goal_reached"
    case milesRaceWon = "miles_race_won"
    /// Every planned day of a challenge week trained, win or lose.
    case planKept = "plan_kept"
    /// Both of you trained your whole plan in a week together.
    case weekTogether = "week_together"
    case cardioWon = "cardio_won"
    case ballWon = "ball_won"
    case bingoWon = "bingo_won"
    /// Everyone kept the sun up to the end.
    case sunKept = "sun_kept"
    /// Everyone's leg was done in time.
    case relayFinished = "relay_finished"
    case matchWon = "match_won"
    case pushUpsWon = "push_ups_won"
    case mostRepsWon = "most_reps_won"
    case deckWon = "deck_won"
    case hangWon = "hang_won"
    case fastestMileWon = "fastest_mile_won"
    case firstMilesWon = "first_miles_won"
    /// Won by the month, by a challenge that starts itself.
    case planWon = "plan_won"
    case bestsWon = "bests_won"
}

public struct TrophyCountRecord: Codable, Hashable, Sendable, Identifiable {
    public var kind: TrophyKind
    public var count: Int

    public var id: TrophyKind { kind }
}
