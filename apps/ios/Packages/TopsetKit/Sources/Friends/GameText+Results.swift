import Contracts
import Foundation

/// How a finished game reads on its page.
extension GameText {
    /// "Riley held the ball", "Bingo", "You reached the flag", "You’re the last one in".
    static func title(_ result: ChallengeResultRecord) -> String {
        let winners = names(result, .won)
        let isWon = result.outcome == .won
        switch result.kind {
        case .ball:
            return isWon
                ? String(localized: "\(names(result, .lost)) held the ball") : String(localized: "You held the ball")
        case .bingo where result.outcome != .tied:
            guard isWon else { return String(localized: "\(winners) won") }
            let hasRow = result.members.first(where: \.me)?.line?.isEmpty == false
            return hasRow ? String(localized: "Bingo") : String(localized: "You won")
        case .sun, .relay: return ChallengeText.outcome(result)
        default:
            if result.outcome == .tied { return String(localized: "It’s a tie") }
            return isWon ? String(localized: "You won") : String(localized: "\(winners) won")
        }
    }

    private static func names(_ result: ChallengeResultRecord, _ outcome: ChallengeOutcome) -> String {
        RaceText.who(
            result.members.filter { !$0.me && $0.outcome == outcome }.map { FriendsText.firstName($0.displayName) })
    }
}
