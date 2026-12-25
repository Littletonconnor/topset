import Contracts
import Foundation

/// What a finished game is called, and what each person did in it.
extension ChallengeText {
    /// "Pass the ball", "Bingo", "Keep the sun up", "Relay", "Match me"; nothing for a challenge that isn't a game.
    static func game(_ kind: ChallengeResultRecord.Kind) -> String {
        switch kind {
        case .ball: String(localized: "Pass the ball")
        case .bingo: String(localized: "Bingo")
        case .sun: String(localized: "Keep the sun up")
        case .relay: String(localized: "Relay")
        case .match: String(localized: "Match me")
        case .week, .duel, .season, .goal, .miles, .leagueWeek, .milesGoal, .milesWeek, .milesRace, .both, .minutes:
            ""
        }
    }

    /// "Held the ball", "5 squares", "3.1 mi", "2 letters", "3 of 4 days".
    static func gameScore(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        switch kind {
        case .ball:
            return member.outcome == .lost ? String(localized: "Held the ball") : String(localized: "Passed it on")
        case .bingo:
            let count = member.squares?.count ?? 0
            return count == 1 ? String(localized: "1 square") : String(localized: "\(count) squares")
        case .match:
            let count = member.letters ?? 0
            return count == 0
                ? String(localized: "No letters")
                : count == 1 ? String(localized: "1 letter") : String(localized: "\(count) letters")
        case .relay: return distance(member.metres ?? 0)
        default:
            guard let trained = member.trained, let planned = member.planned else { return points(member.score) }
            return String(localized: "\(trained) of \(planned) days")
        }
    }
}
