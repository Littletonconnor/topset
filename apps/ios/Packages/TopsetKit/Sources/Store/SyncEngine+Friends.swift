import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Friends: the waiting switches, removals and challenge answers go up, then the tab,
/// the lifter's link and switches, and each friend's page the phone keeps
/// come down. Reads only the lifter's own session can make.
extension SyncEngine {
    func sendFriends(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        let parts = entry.recordID.split(separator: ":").map(String.init)
        switch entry.kind {
        case .putFriendSharing:
            try await api.putFriendSharing(friendsState().sharing)
        case .removeFriend:
            try await api.removeFriend(entry.recordID)
        case .blockFriend:
            try await api.blockFriend(entry.recordID)
        case .unblockFriend:
            try await api.unblockFriend(entry.recordID)
        case .reportFriend:
            guard parts.count == 3, let reason = FriendReportRecord.Reason(rawValue: parts[2]) else { return }
            try await api.reportFriend(parts[0], report: FriendReportRecord(id: parts[1], reason: reason))
        case .askFriend, .acceptFriendAsk, .declineFriendAsk: try await sendAsk(entry, using: api)
        case .putPhoto, .deletePhoto: try await sendPhoto(entry.kind, using: api)
        case .declineChallenge: try await api.declineChallenge(entry.recordID)
        case .pauseChallenge: try await api.pauseChallenge(entry.recordID)
        case .leaveChallenge: try await api.leaveChallenge(entry.recordID)
        case .putAutomatic:
            guard let kind = AutomaticChallengesRecord.Kind(rawValue: entry.recordID),
                let challenge = friendsState().automatic[kind]
            else { return }
            try await api.setAutomatic(kind, on: challenge.on)
            // Where everyone stands comes back on this pass, not in a few minutes.
            pulledFriendDetailsAt = nil
        case .playChallenge:
            guard let (challengeID, go) = ChallengeGo.read(entry.recordID) else { return }
            try await api.sendGo(go, in: challengeID)
        default:
            return
        }
    }

    /// How often friends' pages, runs together and last month's awards
    /// are read. A page also reads itself when it opens, so only the copy
    /// shown for its first moment is ever this old.
    static let friendDetailsInterval: TimeInterval = 5 * 60

    /// The tab, link and challenges on every pass, and the rest every few
    /// minutes. A friend who left drops their page.
    func pullFriends(using api: TopsetAPI, now: Date) async throws {
        let state = friendsState()
        async let challenges = api.challenges()
        take(try await api.friends(), into: state, now: now)
        takeChallenges(try await challenges, into: state)
        try await pullAroundFriends(using: api, now: now)
    }

    func take(_ latest: FriendsTabRecord, into state: FriendsState, now: Date) {
        var tab = latest
        // Stopping goes up after this read or fails for now: the week with friends stays gone meanwhile.
        if waiting(.leaveProgram) { tab.together = nil }
        tab.asks = unanswered(tab.asks)
        tab.blocked = blocked(tab.blocked, kept: state.tab.blocked)
        state.apply(tab, at: now)
        for page in friendPages(isFriend: false, in: tab) { modelContext.delete(page) }
        pruneFriendLifts(to: tab, now: now)
    }

    /// The pages the phone keeps of people who are friends in `tab`, or of those who no longer are.
    private func friendPages(isFriend: Bool, in tab: FriendsTabRecord) -> [FriendPageState] {
        let friendIDs = Set(tab.people.filter { !$0.me }.map(\.athleteID))
        let pages = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<FriendPageState>()) } ?? []
        return pages.filter { friendIDs.contains($0.id) == isFriend }
    }

    /// The lifter's link, and what is read every few minutes.
    func pullAroundFriends(using api: TopsetAPI, now: Date) async throws {
        let state = friendsState()
        // The server makes the link on a profile, which goes up once the lifter signs in;
        // one still waiting to go up may not be there yet.
        if state.linkCode == nil, !waiting(.putProfile),
            try modelContext.fetchCount(FetchDescriptor<Athlete>()) > 0
        {
            state.apply(try await api.friendLink())
        }
        if let pulledFriendDetailsAt, now.timeIntervalSince(pulledFriendDetailsAt) < Self.friendDetailsInterval {
            return
        }
        try await pullFriendDetails(into: state, using: api)
        await pullPeople(into: state, using: api, now: now)
        await refresh(friendPages(isFriend: true, in: state.tab), using: api, now: now)
        pulledFriendDetailsAt = now
    }

    /// The lifter's switches, runs together, last month's awards and friends' photos. A
    /// switch still waiting to go up keeps the phone's value.
    private func pullFriendDetails(into state: FriendsState, using api: TopsetAPI) async throws {
        async let sharing = api.friendSharing()
        async let runs = api.runsTogether()
        await pullMonth(into: state, using: api)
        await pullLeaderboard(into: state, using: api)
        await pullAutomatic(into: state, using: api)
        await pullPhotos(into: state, using: api)
        let latestSharing = try await sharing
        if !waiting(.putFriendSharing) { state.apply(latestSharing) }
        state.apply(try await runs)
    }

    /// Reads the pages of friends opened before, side by side.
    private func refresh(_ pages: [FriendPageState], using api: TopsetAPI, now: Date) async {
        await withTaskGroup { group in
            for id in Set(pages.map(\.id)) {
                group.addTask { await self.refreshPage(id, using: api, now: now) }
            }
        }
    }

    private func refreshPage(_ id: String, using api: TopsetAPI, now: Date) async {
        do {
            let latest = try await api.friend(id)
            storedPage(id)?.apply(withAsksWaiting(latest), at: now)
        } catch APIError.rejected(status: 404, _) {
            // Unfriended since the tab was read: the page goes now.
            if let page = storedPage(id) { modelContext.delete(page) }
        } catch {
            // One page failing leaves its last copy; the others still refresh.
            Self.log.error("Friend page read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.page")
        }
    }

    func storedPage(_ id: String) -> FriendPageState? {
        var descriptor = FetchDescriptor<FriendPageState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try modelContext.fetch(descriptor) }?.first
    }

    /// Last month's awards, best effort: a failed read keeps the last copy
    /// and never stops the friend pages from refreshing.
    private func pullMonth(into state: FriendsState, using api: TopsetAPI) async {
        guard state.hasFriends else {
            state.apply(nil as FriendsMonthRecord?)
            return
        }
        do {
            state.apply(try await api.friendsMonth())
        } catch {
            Self.log.error("Friends month read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.month")
        }
    }

    /// The leaderboard, best effort as last month's awards are.
    private func pullLeaderboard(into state: FriendsState, using api: TopsetAPI) async {
        guard state.hasFriends else {
            state.apply(nil as FriendLeaderboardRecord?)
            return
        }
        do {
            state.apply(try await api.friendLeaderboard())
        } catch {
            Self.log.error("Leaderboard read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.leaderboard")
        }
    }

    /// The challenges that start themselves, best effort too. A switch still waiting to go up keeps the phone's copy.
    private func pullAutomatic(into state: FriendsState, using api: TopsetAPI) async {
        guard state.hasFriends else {
            state.apply(nil as AutomaticChallengesRecord?)
            return
        }
        do {
            let latest = try await api.automaticChallenges()
            if !waiting(.putAutomatic) { state.apply(latest) }
        } catch {
            Self.log.error("Automatic challenges read failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "friends.automatic")
        }
    }

    /// Reads them as their page opens, so a walk just finished counts.
    func pullAutomatic(using api: TopsetAPI) async throws {
        let latest = try await api.automaticChallenges()
        let state = friendsState()
        guard state.hasFriends, !waiting(.putAutomatic) else { return }
        state.apply(latest)
        save()
    }

    /// Reads the leaderboard as its page opens, so a workout just finished is on it.
    func pullLeaderboard(using api: TopsetAPI) async throws {
        let leaderboard = try await api.friendLeaderboard()
        let state = friendsState()
        guard state.hasFriends else { return }
        state.apply(leaderboard)
        save()
    }

    /// Adds the link's owner, then reads the tab so the new friend is on it.
    func acceptFriend(code: String, using api: TopsetAPI, now: Date) async throws -> FriendRecord {
        let friend = try await api.acceptFriendInvite(code: code)
        pulledFriendDetailsAt = nil
        try await pullFriends(using: api, now: now)
        save()
        return friend
    }

    /// Reads one friend's page into the phone, so it opens at once next time.
    func pullFriendPage(_ id: String, using api: TopsetAPI, now: Date) async throws {
        let page = withAsksWaiting(try await api.friend(id))
        if let stored = storedPage(id) {
            stored.apply(page, at: now)
        } else {
            modelContext.insert(FriendPageState(page, at: now))
        }
        save()
    }

    /// A new link; the old one stops working.
    func replaceFriendLink(using api: TopsetAPI) async throws {
        friendsState().apply(try await api.replaceFriendLink())
        save()
    }

    /// The link, made on the server the first time it is asked for.
    func pullFriendLink(using api: TopsetAPI) async throws {
        friendsState().apply(try await api.friendLink())
        save()
    }

    /// The one Friends row, made on first use.
    func friendsState() -> FriendsState {
        let id = FriendsState.rowID
        var descriptor = FetchDescriptor<FriendsState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let found = Diagnostics.attempt({ try modelContext.fetch(descriptor) })?.first { return found }
        let made = FriendsState(at: .now)
        modelContext.insert(made)
        return made
    }

    /// Whether a change of this kind is still to go up. Counted in a fresh context, because
    /// this actor's own can still hold one that was just sent.
    func waiting(_ kind: OutboxEntry.Kind) -> Bool {
        let raw = kind.rawValue
        let predicate = #Predicate<OutboxEntry> { $0.kindRaw == raw }
        let fresh = ModelContext(modelContainer)
        return (Diagnostics.attempt { try fresh.fetchCount(FetchDescriptor(predicate: predicate)) } ?? 0) > 0
    }
}
