import APIClient
import Contracts
import Foundation
import SwiftData

/// The read an open app makes each minute: one request for everything kept
/// fresh, answered with only the parts that changed. Most minutes nothing has,
/// so the phone decodes and writes nothing.
extension SyncEngine {
    /// What the phone holds from the last read, to ask for only what changed since.
    struct HeldParts {
        var stamps: [String: String]
        /// When every part was last asked for whole.
        var wholeAt: Date
        /// The Friends row as those parts left it.
        var friendsVersion: Int
    }

    /// Everything is asked for whole this often, so a copy that went wrong here puts itself right.
    static let wholeInterval: TimeInterval = 5 * 60

    /// Reads what changed and writes it, each part as its own read would.
    func pullLatest(using api: TopsetAPI, now: Date) async throws {
        let friends = friendsState()
        let held = stillHeld(friends, now: now)
        let latest = try await api.latest(held: held?.stamps ?? [:], reportsSince: newestReport())
        if let list = latest.proposals.value { take(list) }
        if let list = latest.connections.value { take(list.connections, now: now) }
        if let list = latest.reports.value { take(list.reports) }
        if let list = latest.insights.value { take(list) }
        if let list = latest.goals.value { take(list.goals, now: now) }
        if let tab = latest.friends.value { take(tab, into: friends, now: now) }
        if let challenges = latest.challenges.value { takeChallenges(challenges, into: friends) }
        if let list = latest.features?.value { await FeatureSwitches.shared.take(list) }
        heldParts = HeldParts(stamps: latest.stamps, wholeAt: held?.wholeAt ?? now, friendsVersion: friends.version)
    }

    /// What was held, unless something could have moved the phone's copy away from the server's since:
    /// a change sent or still waiting, or a tap in Friends.
    private func stillHeld(_ friends: FriendsState, now: Date) -> HeldParts? {
        guard let heldParts, now.timeIntervalSince(heldParts.wholeAt) < Self.wholeInterval,
            friends.version == heldParts.friendsVersion, waitingCount() == 0
        else { return nil }
        return heldParts
    }
}
