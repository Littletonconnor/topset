import Contracts
import Foundation

/// Week together: two people, each on their own plan for one week, no winner.
/// The week counts only when both keep every planned day.
extension ChallengeBoardText {
    /// Whether a member has trained every day they planned this week.
    static func kept(_ member: ChallengeMemberRecord) -> Bool {
        guard let trained = member.trained, let planned = member.planned else { return false }
        return planned > 0 && trained >= planned
    }

    /// Days the two still need between them: "3 days to go", "1 day to go", "You both kept your plans".
    static func bothToGo(_ challenge: ChallengeRecord) -> String {
        let joined = challenge.members.filter { $0.state == .joined }
        let left = joined.reduce(0) { $0 + max(0, ($1.planned ?? 0) - ($1.trained ?? 0)) }
        guard left > 0 || joined.isEmpty else { return "You both kept your plans" }
        return left == 1 ? "1 day to go" : "\(left) days to go"
    }

    /// "Alex has 2 of 3 days. You have 3 of 3.": the friend first, so the
    /// line says who the week is waiting on.
    static func bothLine(_ challenge: ChallengeRecord) -> String? {
        guard let me = me(challenge), let other = others(challenge).first,
            let mine = me.trained, let myPlan = me.planned, let theirs = other.trained, let theirPlan = other.planned
        else { return nil }
        let name = FriendsText.firstName(other.displayName)
        return "\(name) has \(theirs) of \(theirPlan) days. You have \(mine) of \(myPlan)."
    }
}
