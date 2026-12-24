import Contracts
import DesignSystem
import Foundation
import Store

/// How a challenge ended: who won, by how much, and what each did in it.
struct RaceResult: Equatable, Identifiable {
    let id: String
    let challengeID: String
    let kind: Race.Kind
    /// The lift it was on, for one lift.
    let exerciseID: String?
    /// "2026-12-21" and "2026-12-27".
    let from: String
    let to: String
    let outcome: ChallengeOutcome
    let me: Race.Side
    let friend: Race.Side
    /// "You reached the top", "You won", "Jo won", "It’s a tie".
    let title: String
    /// "by 2.3 mi", "You 52 of 52 sets, Riley 41 of 45", "You +3.2%, Jo +1.9%".
    let detail: String
    /// The winner's challenges won against the other, this one with them, and whose
    /// they are: "Your first win against Jo", "Jo has won 3 against you".
    let wins: String?

    /// Nil for any result that is not between two people.
    ///
    /// - Parameter past: every result on the phone, for how often the winner has won.
    init?(_ result: ChallengeResultRecord, past: [ChallengeResultRecord], colors: [String: PlateColor]) {
        let kinds: [ChallengeResultRecord.Kind: Race.Kind] = [
            .week: .workouts, .duel: .lift, .miles: .distance, .minutes: .minutes,
        ]
        guard let kind = kinds[result.kind], let mine = result.members.first(where: \.me),
            let theirs = result.members.first(where: { !$0.me })
        else { return nil }
        id = result.id
        challengeID = result.challengeID
        self.kind = kind
        exerciseID = result.exerciseID
        (from, to) = (result.from, result.to)
        outcome = result.outcome
        let side = { (member: ResultMemberRecord) in
            // Extra workouts past the plan don't count.
            let planned = max(1, member.planned ?? 1)
            var side = Race.Side(
                id: member.athleteID, name: member.displayName, me: member.me,
                color: colors[member.athleteID] ?? (member.me ? .blue : .red),
                done: min(member.trained ?? 0, planned), planned: planned, metres: member.metres ?? 0)
            if let sets = member.sets, let plan = member.plannedSets, plan > 0 {
                side.sets = Race.Side.Sets(done: min(sets, plan), planned: plan)
            }
            if kind == .minutes { side.minutes = Int(member.score) }
            side.gains = [.start, .init(along: 0.9, gain: member.gainPct ?? 0)]
            return side
        }
        me = side(mine)
        friend = side(theirs)
        title = Self.title(result.outcome, kind: kind, me: me, friend: friend)
        detail = Self.detail(result.outcome, kind: kind, me: me, friend: friend)
        let count = past.count { other in
            kinds[other.kind] != nil && other.to <= result.to && other.outcome == result.outcome
                && other.members.contains { $0.athleteID == theirs.athleteID }
        }
        let name = friend.firstName
        wins =
            switch result.outcome {
            case .tied: nil
            case .won:
                count <= 1
                    ? String(localized: "Your first win against \(name)")
                    : String(localized: "You’ve won \(count) against \(name)")
            case .lost:
                count <= 1
                    ? String(localized: "\(name)’s first win against you")
                    : String(localized: "\(name) has won \(count) against you")
            }
    }

    var sides: [Race.Side] { [me, friend] }

    /// How many weeks it ran, for going again on the same lift.
    var weeks: Int { max(1, (ChallengeText.days(from: from, to: to) + 1) / 7) }

    private static func title(
        _ outcome: ChallengeOutcome, kind: Race.Kind, me: Race.Side, friend: Race.Side
    ) -> String {
        let top = kind == .workouts && me.share == 1
        return switch outcome {
        case .won: top ? String(localized: "You reached the top") : String(localized: "You won")
        case .lost: String(localized: "\(friend.firstName) won")
        case .tied: top ? String(localized: "You both reached the top") : String(localized: "It’s a tie")
        }
    }

    private static func detail(
        _ outcome: ChallengeOutcome, kind: Race.Kind, me: Race.Side, friend: Race.Side
    ) -> String {
        guard Race.Kind.cardio.contains(kind) else {
            let mine = RaceText.figure(me, kind: kind)
            let theirs = RaceText.figure(friend, kind: kind)
            return kind == .workouts && me.sets != nil
                ? String(localized: "You \(mine) sets, \(friend.firstName) \(theirs)")
                : String(localized: "You \(mine), \(friend.firstName) \(theirs)")
        }
        return outcome == .tied
            ? String(localized: "\(RaceText.figure(me, kind: kind)) each")
            : String(localized: "by \(RaceText.apart(me, friend, kind: kind))")
    }

    /// The card it shares: the lifter's own figure, and the friend only as "a friend".
    var share: ShareMoment {
        let kicker =
            switch outcome {
            case .won: String(localized: "Won")
            case .tied: String(localized: "Tied")
            case .lost: String(localized: "Finished")
            }
        let line =
            switch kind {
            case .distance: String(localized: "walked and run")
            case .minutes: String(localized: "of cardio")
            case .workouts:
                me.sets == nil ? String(localized: "workouts of my plan") : String(localized: "sets of my plan")
            case .lift:
                String(localized: "est. max on \(exerciseID.map { Catalog.name($0) } ?? RaceText.name(kind))")
            }
        let figure = RaceText.figure(me, kind: kind)
        return ShareMoment(
            kind: .challenge, kicker: kicker, title: String(localized: "Challenge with a friend"), exerciseID: nil,
            headline: figure, headlineWithoutWeights: figure, detail: line, detailWithoutWeights: line)
    }
}
