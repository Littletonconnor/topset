import Contracts
import Foundation

/// How a challenge with several friends ended. Everyone level at the top won it.
extension RaceResult {
    /// "You won", "You and Maya won", "Jo won", "It’s a tie" when nobody did anything.
    static func title(_ outcome: ChallengeOutcome, winners: [ResultMemberRecord]) -> String {
        if outcome == .tied { return String(localized: "It’s a tie") }
        let who = RaceText.who(winners.filter { !$0.me }.map { FriendsText.firstName($0.displayName) })
        guard outcome == .won else { return String(localized: "\(who) won") }
        return who.isEmpty ? String(localized: "You won") : String(localized: "You and \(who) won")
    }

    /// Under it, the lifter's place: "You came 3rd of 4"; "All 4 of you finished level" for a
    /// tie; or for two sides, what each did: "Your side did 82% of its plans, theirs 74%".
    static func place(_ outcome: ChallengeOutcome, kind: Race.Kind, sides: [Race.Side]) -> String {
        if kind == .workouts {
            let rope = RaceRope(sides)
            let (mine, theirs) = (Int((rope.mine.share * 100).rounded()), Int((rope.theirs.share * 100).rounded()))
            return String(localized: "Your side did \(mine)% of its plans, theirs \(theirs)%")
        }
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
