import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends's challenge parts: a result that just ended, invites and
/// running challenges, and the link to Past challenges.
extension FriendsScreen {
    /// Results this recent show once at the top of the tab; older ones only in Past challenges.
    static let freshResultDays = 14

    /// A result that just ended, then challenges that are running or need an
    /// answer, above This week: what is live comes first.
    @ViewBuilder
    func challengesTop(_ state: FriendsState?, tab: FriendsTabRecord) -> some View {
        let challenges = state?.challenges ?? .empty
        let today = LocalDate.string(for: .now)
        let result = Self.unseen(challenges, seen: state?.seenResults ?? [], today: today)
        if let result {
            ChallengeResultCard(result: result, leads: !asked(state)) {
                revealing = ChallengeResultRoute(id: result.id)
            }
        }
        let groups = state?.clubs ?? .empty
        if !ChallengeItem.isEmpty(challenges, groups) {
            section(challenges, groups, today: today, leads: result == nil && !asked(state))
        }
    }

    /// With nothing running, the explainer or the Start row sits below This
    /// week, out of the way; it gives way to the first-friend card.
    @ViewBuilder
    func challengesBelow(_ state: FriendsState?, tab: FriendsTabRecord) -> some View {
        let challenges = state?.challenges ?? .empty
        let groups = state?.clubs ?? .empty
        if ChallengeItem.isEmpty(challenges, groups) && !showsFirstFriend(state, tab: tab) {
            section(challenges, groups, today: LocalDate.string(for: .now), leads: false)
        }
    }

    /// A friend asked "did you run with me?": it sits first, so its Yes is the page's solid blue button.
    private func asked(_ state: FriendsState?) -> Bool { state?.runsTogether.asks.isEmpty == false }

    private func section(_ challenges: ChallengesRecord, _ groups: ClubsRecord, today: String, leads: Bool)
        -> some View
    {
        FriendsChallengesSection(
            challenges: challenges, groups: groups, today: today, sync: sync, onStart: { starting = ChallengeStart() },
            onAccept: accept,
            onDecline: decline, accepting: accepting, leads: leads)
    }

    /// "Riley's in": the lifter's only friend, before either has played.
    @ViewBuilder
    func firstFriend(_ state: FriendsState?, tab: FriendsTabRecord) -> some View {
        if showsFirstFriend(state, tab: tab), let friend = tab.people.first(where: { !$0.me }) {
            FirstFriendCard(
                friend: friend, leads: !asked(state), onDismiss: { firstFriendDone = true },
                onChallenge: { starting = ChallengeStart(friend: friend, kind: .week) })
        }
    }

    func showsFirstFriend(_ state: FriendsState?, tab: FriendsTabRecord) -> Bool {
        let challenges = state?.challenges ?? .empty
        return !firstFriendDone && tab.people.filter { !$0.me }.count == 1
            && ChallengeRowText.isEmpty(challenges) && challenges.past.isEmpty
    }

    /// The newest result not yet seen, from the last two weeks.
    static func unseen(_ challenges: ChallengesRecord, seen: Set<String>, today: String) -> ChallengeResultRecord? {
        guard let today = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -Self.freshResultDays, to: today)
        else { return nil }
        let since = LocalDate.string(for: cutoff)
        return challenges.past.first { !seen.contains($0.id) && $0.to >= since }
    }

    /// Rematch for a week, a duel or a miles duel against one friend still on the tab.
    func rematch(for result: ChallengeResultRecord, tab: FriendsTabRecord) -> (() -> Void)? {
        guard let start = Self.rematchStart(for: result, tab: tab) else { return nil }
        return {
            ChallengesBook(context: context).markSeen([result.id])
            starting = start
        }
    }

    /// The start sheet's rematch of a week, a duel or a miles duel, against
    /// one friend still on the tab, from the Monday; nil for any other result.
    static func rematchStart(for result: ChallengeResultRecord, tab: FriendsTabRecord) -> ChallengeStart? {
        guard let kind = pairKind(result.kind),
            let other = result.members.first(where: { !$0.me }),
            let friend = tab.people.first(where: { $0.athleteID == other.athleteID })
        else { return nil }
        let spec = ChallengeSpecRecord(
            id: result.challengeID, kind: kind, friendIDs: [friend.athleteID],
            exerciseID: result.exerciseID, weeks: nil, starts: .monday,
            even: kind == .miles && result.members.contains { $0.gainPct != nil })
        return ChallengeStart(friend: friend, kind: kind, lifts: result.exerciseID.map { [$0] } ?? [], rematch: spec)
    }

    /// The challenge a pair's result came from; nil for a league, a season or a goal.
    static func pairKind(_ kind: ChallengeResultRecord.Kind) -> ChallengeKind? {
        switch kind {
        case .week: .week
        case .duel: .duel
        case .miles: .miles
        case .both: .both
        case .leagueWeek, .season, .goal, .milesGoal, .milesWeek, .milesRace: nil
        }
    }

    func accept(_ challenge: ChallengeRecord) {
        accepting = challenge.id
        Task {
            let answer = await sync.acceptChallenge(challenge.id)
            accepting = nil
            refusal = Self.refusal(answer)
            if refusal == nil { ChallengeGuide.markSeen(challenge.kind) }
        }
    }

    /// What to tell the lifter when joining didn't work; nil when it did.
    static func refusal(_ answer: SyncService.ChallengeAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to join challenges.")
        case .offline: String(localized: "Connect to the internet to accept.")
        }
    }

    func decline(_ challenge: ChallengeRecord) {
        ChallengesBook(context: context).decline(challenge.id)
        sync.schedule()
    }
}
