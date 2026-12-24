import Contracts
import DesignSystem
import Foundation
import Store

/// How a race ended: who won, by how much, and what each did in it.
struct RaceResult: Equatable, Identifiable {
    let id: String
    let challengeID: String
    let kind: Race.Kind
    let outcome: ChallengeOutcome
    let me: Race.Side
    let friend: Race.Side
    /// "You won", "Jo won", "It’s a tie".
    let title: String
    /// "by 2.3 mi", or "4 of 4 workouts to 3 of 4".
    let detail: String
    /// The winner's races won against the other, this one with them: "First win", "3 wins".
    let wins: String?

    /// Nil for any result that is not a race between two people.
    ///
    /// - Parameter past: every result on the phone, for how often the winner has won.
    init?(_ result: ChallengeResultRecord, past: [ChallengeResultRecord], colors: [String: PlateColor]) {
        let kinds: [ChallengeResultRecord.Kind: Race.Kind] = [.week: .workouts, .miles: .distance]
        guard let kind = kinds[result.kind], let mine = result.members.first(where: \.me),
            let theirs = result.members.first(where: { !$0.me })
        else { return nil }
        id = result.id
        challengeID = result.challengeID
        self.kind = kind
        outcome = result.outcome
        let side = { (member: ResultMemberRecord) in
            // Extra workouts past the plan don't make the bar longer.
            let planned = max(1, member.planned ?? 1)
            return Race.Side(
                id: member.athleteID, name: member.displayName, me: member.me,
                color: colors[member.athleteID] ?? (member.me ? .blue : .red),
                done: min(member.trained ?? 0, planned), planned: planned, metres: member.metres ?? 0)
        }
        me = side(mine)
        friend = side(theirs)
        title =
            switch result.outcome {
            case .won: String(localized: "You won")
            case .lost: String(localized: "\(friend.firstName) won")
            case .tied: String(localized: "It’s a tie")
            }
        switch kind {
        case .distance:
            detail =
                result.outcome == .tied
                ? String(localized: "\(FriendsText.distance(me.metres)) each")
                : String(localized: "by \(FriendsText.distance(abs(me.metres - friend.metres)))")
        case .workouts:
            detail = String(
                localized: "You \(me.done) of \(me.planned), \(friend.firstName) \(friend.done) of \(friend.planned)")
        }
        let count = past.count { other in
            kinds[other.kind] != nil && other.to <= result.to && other.outcome == result.outcome
                && other.members.contains { $0.athleteID == theirs.athleteID }
        }
        wins =
            result.outcome == .tied
            ? nil : count <= 1 ? String(localized: "First win") : String(localized: "\(count) wins")
    }

    /// The wins on their own line, with the friend's name when they are the friend's.
    var winsLine: String? {
        wins.map { outcome == .won ? $0 : String(localized: "\($0) for \(friend.firstName)") }
    }

    /// The card it shares: the lifter's own figure, and the friend only as "a friend".
    var share: ShareMoment {
        let figure =
            kind == .distance ? FriendsText.distance(me.metres) : String(localized: "\(me.done) of \(me.planned)")
        let kicker =
            switch outcome {
            case .won: String(localized: "Won")
            case .tied: String(localized: "Tied")
            case .lost: String(localized: "Raced")
            }
        let line = kind == .distance ? String(localized: "walked and run") : String(localized: "workouts of my plan")
        return ShareMoment(
            kind: .challenge, kicker: kicker, title: String(localized: "Race with a friend"), exerciseID: nil,
            headline: figure, headlineWithoutWeights: figure, detail: line, detailWithoutWeights: line)
    }
}
