import Contracts
import DesignSystem
import Store
import SwiftUI

/// The Friends tab's challenge parts: a result that just ended, invites and
/// running challenges, and the link to Past challenges.
extension FriendsScreen {
    /// A rematch to offer: the friend and the challenge it repeats.
    struct Rematch: Identifiable {
        let friend: FriendRecord
        let spec: ChallengeSpecRecord
        var id: String { spec.id }
    }

    /// Results this recent show once at the top of the tab; older ones only in Past challenges.
    static let freshResultDays = 14

    @ViewBuilder
    func challengesTop(_ state: FriendsState?, tab: FriendsTabRecord) -> some View {
        let challenges = state?.challenges ?? .empty
        let today = LocalDate.string(for: .now)
        if let result = unseen(challenges, seen: state?.seenResults ?? [], today: today) {
            ChallengeResultCard(
                result: result, onRematch: rematch(for: result, tab: tab),
                onDone: { ChallengesBook(context: context).markSeen([result.id]) })
        }
        FriendsChallengesSection(
            challenges: challenges, today: today, onAccept: accept, onDecline: decline, accepting: accepting)
    }

    /// The newest result not yet seen, from the last two weeks.
    func unseen(_ challenges: ChallengesRecord, seen: Set<String>, today: String) -> ChallengeResultRecord? {
        guard let today = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -Self.freshResultDays, to: today)
        else { return nil }
        let since = LocalDate.string(for: cutoff)
        return challenges.past.first { !seen.contains($0.id) && $0.to >= since }
    }

    /// Rematch for a week, a duel or a miles duel against one friend still on the tab.
    func rematch(for result: ChallengeResultRecord, tab: FriendsTabRecord) -> (() -> Void)? {
        guard let kind = Self.pairKind(result.kind),
            let other = result.members.first(where: { !$0.me }),
            let friend = tab.people.first(where: { $0.athleteID == other.athleteID })
        else { return nil }
        let spec = ChallengeSpecRecord(
            id: result.challengeID, kind: kind, friendIDs: [friend.athleteID],
            exerciseID: result.exerciseID, weeks: nil, starts: .monday,
            even: kind == .miles && result.members.contains { $0.gainPct != nil })
        return {
            ChallengesBook(context: context).markSeen([result.id])
            rematching = Rematch(friend: friend, spec: spec)
        }
    }

    /// The challenge a pair's result came from; nil for a league, a season or a goal.
    static func pairKind(_ kind: ChallengeResultRecord.Kind) -> ChallengeKind? {
        switch kind {
        case .week: .week
        case .duel: .duel
        case .miles: .miles
        case .leagueWeek, .season, .goal, .milesGoal: nil
        }
    }

    func accept(_ challenge: ChallengeRecord) {
        accepting = challenge.id
        Task {
            let answer = await sync.acceptChallenge(challenge.id)
            accepting = nil
            switch answer {
            case .done: break
            case .refused(let why): refusal = why
            case .needsAccount: refusal = String(localized: "Sign in to join challenges.")
            case .offline: refusal = String(localized: "Connect to the internet to accept.")
            }
        }
    }

    func decline(_ challenge: ChallengeRecord) {
        ChallengesBook(context: context).decline(challenge.id)
        sync.schedule()
    }
}
