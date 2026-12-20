import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Friends: the waiting cheers, switches, removals and challenge answers go up, then the tab,
/// the lifter's link and switches, and each friend's page the phone keeps
/// come down. Reads only the lifter's own session can make (RFC 0030).
extension SyncEngine {
    func sendFriends(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        let parts = entry.recordID.split(separator: ":").map(String.init)
        switch entry.kind {
        case .putFriendSharing:
            try await api.putFriendSharing(friendsState().sharing)
        case .cheerWorkout:
            guard parts.count == 2 else { return }
            try await api.cheer(friend: parts[0], session: parts[1])
        case .uncheerWorkout:
            guard parts.count == 2 else { return }
            try await api.uncheer(friend: parts[0], session: parts[1])
        case .removeFriend:
            try await api.removeFriend(entry.recordID)
        case .blockFriend:
            try await api.blockFriend(entry.recordID)
        case .reportFriend:
            guard parts.count == 3, let reason = FriendReportRecord.Reason(rawValue: parts[2]) else { return }
            try await api.reportFriend(parts[0], report: FriendReportRecord(id: parts[1], reason: reason))
        case .declineChallenge: try await api.declineChallenge(entry.recordID)
        case .pauseChallenge: try await api.pauseChallenge(entry.recordID)
        case .leaveChallenge: try await api.leaveChallenge(entry.recordID)
        default:
            return
        }
    }

    /// The tab, link and switches, and the pages of friends opened before. A
    /// friend who left drops their page; a switch still waiting to go up keeps
    /// the phone's value.
    func pullFriends(using api: TopsetAPI, now: Date) async throws {
        let state = friendsState()
        let tab = try await api.friends()
        state.apply(tab, at: now)
        if state.linkCode == nil { state.apply(try await api.friendLink()) }
        if !waiting(.putFriendSharing) { state.apply(try await api.friendSharing()) }
        try await pullChallenges(into: state, using: api)
        state.apply(try await api.clubs())
        state.apply(try await api.runsTogether())
        await pullMonth(into: state, using: api)
        let friendIDs = Set(tab.people.filter { !$0.me }.map(\.athleteID))
        for page in (try? modelContext.fetch(FetchDescriptor<FriendPageState>())) ?? [] {
            guard friendIDs.contains(page.id) else {
                modelContext.delete(page)
                continue
            }
            do {
                page.apply(try await api.friend(page.id), at: now)
            } catch APIError.rejected(status: 404, _) {
                // Unfriended since the tab was read: the page goes now.
                modelContext.delete(page)
            } catch {
                // One page failing leaves its last copy; the others still refresh.
                Self.log.error("Friend page read failed: \(String(describing: error), privacy: .public)")
                Diagnostics.report(error, area: "friends.page")
            }
        }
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

    /// Adds the link's owner, then reads the tab so the new friend is on it.
    func acceptFriend(code: String, using api: TopsetAPI, now: Date) async throws -> FriendRecord {
        let friend = try await api.acceptFriendInvite(code: code)
        try await pullFriends(using: api, now: now)
        save()
        return friend
    }

    /// Reads one friend's page into the phone, so it opens at once next time.
    func pullFriendPage(_ id: String, using api: TopsetAPI, now: Date) async throws {
        let page = try await api.friend(id)
        var descriptor = FetchDescriptor<FriendPageState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let stored = try? modelContext.fetch(descriptor).first {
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
        if let found = try? modelContext.fetch(descriptor).first { return found }
        let made = FriendsState(at: .now)
        modelContext.insert(made)
        return made
    }

    private func waiting(_ kind: OutboxEntry.Kind) -> Bool {
        let raw = kind.rawValue
        let predicate = #Predicate<OutboxEntry> { $0.kindRaw == raw }
        return ((try? modelContext.fetchCount(FetchDescriptor(predicate: predicate))) ?? 0) > 0
    }
}
