import Contracts
import Foundation

/// How a challenge with several friends ended. Everyone level at the top won it.
extension RaceResult {
    /// "You won", "You and Maya won", "Jo won", "It’s a tie" when nobody did anything.
    static func title(_ outcome: ChallengeOutcome, winners: [ResultMemberRecord], reachedTop: Bool) -> String {
        if outcome == .tied { return String(localized: "It’s a tie") }
        let others = winners.filter { !$0.me }.map { FriendsText.firstName($0.displayName) }
        guard outcome == .won else { return String(localized: "\(RaceText.who(others)) won") }
        if others.isEmpty {
            return reachedTop ? String(localized: "You reached the top") : String(localized: "You won")
        }
        let who = RaceText.who(others)
        return reachedTop
            ? String(localized: "You and \(who) reached the top") : String(localized: "You and \(who) won")
    }

    /// Under it, the lifter's place: "You came 3rd of 4"; "All 4 of you finished level" for a tie.
    static func place(_ outcome: ChallengeOutcome, kind: Race.Kind, sides: [Race.Side]) -> String {
        let place = Race.placed(sides, kind: kind).first { $0.side.me }?.place ?? 1
        return switch outcome {
        case .won: String(localized: "1st of \(sides.count)")
        case .lost: String(localized: "You came \(RaceText.ordinal(max(2, place))) of \(sides.count)")
        case .tied: String(localized: "All \(sides.count) of you finished level")
        }
    }

    /// "Challenge Jo again", "Challenge everyone again", or how many are still friends.
    static func again(_ friends: [Race.Side], of others: [Race.Side]) -> String {
        if friends.count > 1, friends.count == others.count { return String(localized: "Challenge everyone again") }
        return friends.count == 1
            ? String(localized: "Challenge \(friends[0].firstName) again")
            : String(localized: "Challenge \(friends.count) friends again")
    }

    /// Once sent: "Jo has your invite", "Everyone has your invite".
    static func sent(_ friends: [Race.Side]) -> String {
        friends.count == 1
            ? String(localized: "\(friends[0].firstName) has your invite")
            : String(localized: "Everyone has your invite")
    }
}
