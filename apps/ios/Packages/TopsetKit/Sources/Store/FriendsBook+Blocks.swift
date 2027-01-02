import Contracts
import Foundation

/// Blocking someone and taking it back. Neither is ever announced.
extension FriendsBook {
    /// Removes the friend, leaves the group challenges they are both in, and stops either side adding the
    /// other until it is taken back.
    public func block(_ friendID: String, at date: Date = .now) {
        keepApart(friendID, at: date)
        Outbox.enqueue(.blockFriend, recordID: friendID, in: context, at: date)
        commit("friends.block")
    }

    /// Reports the friend to Topset's developer, and blocks them.
    public func report(_ friendID: String, reason: FriendReportRecord.Reason, at date: Date = .now) {
        keepApart(friendID, at: date)
        let reportID = "frp_\(ULID.make(at: date))"
        Outbox.enqueue(.reportFriend, recordID: "\(friendID):\(reportID):\(reason.rawValue)", in: context, at: date)
        commit("friends.report")
    }

    /// Takes a block back, so either can add the other again. They aren't friends until one of them does.
    public func unblock(_ id: String, at date: Date = .now) {
        if let state = state() {
            var tab = state.tab
            tab.blocked?.removeAll { $0.athleteID == id }
            state.apply(tab, at: date)
        }
        Outbox.enqueue(.unblockFriend, recordID: id, in: context, at: date)
        commit("friends.unblock")
    }

    /// Takes the friend off the phone and out of its challenges, and lists them as blocked.
    private func keepApart(_ friendID: String, at date: Date) {
        let name =
            state()?.tab.people.first { $0.athleteID == friendID }?.displayName
            ?? state()?.people?.people.first { $0.athleteID == friendID }?.name
        drop(friendID, at: date)
        guard let state = state() else { return }
        if let name {
            var tab = state.tab
            let others = (tab.blocked ?? []).filter { $0.athleteID != friendID }
            tab.blocked = [BlockedLifterRecord(athleteID: friendID, displayName: name)] + others
            state.apply(tab, at: date)
        }
        state.apply(state.people?.without([friendID]))
        var challenges = state.challenges
        let isShared = { (challenge: ChallengeRecord) in challenge.members.contains { $0.athleteID == friendID } }
        challenges.invites.removeAll(where: isShared)
        challenges.running.removeAll(where: isShared)
        state.apply(challenges)
    }
}
