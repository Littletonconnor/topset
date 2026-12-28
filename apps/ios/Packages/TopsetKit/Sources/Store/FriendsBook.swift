import Contracts
import Foundation
import SwiftData
import os

/// Every write the Friends screens make: the sharing switches, and
/// remove, block and report. Each lands in the phone's copy first and is
/// queued in the outbox in the same save, so the tab changes at once.
@MainActor
public struct FriendsBook {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "friends")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The phone's copy, or nil before the first sync with an account.
    public func state() -> FriendsState? {
        let id = FriendsState.rowID
        var descriptor = FetchDescriptor<FriendsState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// A friend's page as last read, or nil before it was first opened online.
    public func page(of friendID: String) -> FriendPageRecord? {
        var descriptor = FetchDescriptor<FriendPageState>(predicate: #Predicate { $0.id == friendID })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first?.page
    }

    /// Sets what every friend sees.
    public func setSharing(_ sharing: FriendSharingRecord, at date: Date = .now) {
        let state = state() ?? insertState(at: date)
        if sharing.weights { state.weightsToldAt = nil }
        if sharing.friendsOfFriends != .untold { state.findableToldAt = nil }
        state.apply(sharing)
        Outbox.enqueue(.putFriendSharing, recordID: "me", in: context, at: date)
        commit("friends.sharing")
    }

    /// Shows friends the weights of someone who has been told they will see them.
    public func shareWeights(at date: Date = .now) {
        guard let state = state(), state.holdsWeightsBack else { return }
        var sharing = state.sharing
        sharing.weights = true
        setSharing(sharing, at: date)
    }

    /// Notes that the lifter has seen that friends will see their weights.
    public func toldAboutWeights(at date: Date = .now) {
        guard let state = state(), state.tellsAboutWeights, state.weightsToldAt == nil else { return }
        state.weightsToldAt = date
        commit("friends.weights-told")
    }

    /// Shares weights a day after the lifter was told, whether or not they tapped OK.
    ///
    /// - Returns: Whether there is a change to send.
    public func shareWeightsOnceTold(at date: Date = .now) -> Bool {
        guard let state = state(), state.tellsAboutWeights, let told = state.weightsToldAt,
            date.timeIntervalSince(told) >= Self.notice
        else { return false }
        shareWeights(at: date)
        return true
    }

    /// A day to change it before something the lifter was told of starts.
    static let notice: TimeInterval = 24 * 3600

    /// Notes that the lifter saw the page for a record they took, so it shows once.
    public func sawRecord(_ id: String) {
        guard let state = state(), state.takenRecords.contains(id) else { return }
        state.sawRecord(id)
        commit("friends.record")
    }

    /// Ends a friendship quietly, both ways.
    public func remove(_ friendID: String, at date: Date = .now) {
        drop(friendID, at: date)
        Outbox.enqueue(.removeFriend, recordID: friendID, in: context, at: date)
        commit("friends.remove")
    }

    /// Removes the friend and stops either side adding the other again. Never announced.
    public func block(_ friendID: String, at date: Date = .now) {
        drop(friendID, at: date)
        Outbox.enqueue(.blockFriend, recordID: friendID, in: context, at: date)
        commit("friends.block")
    }

    /// Reports the friend to Topset's developer, and blocks them.
    public func report(_ friendID: String, reason: FriendReportRecord.Reason, at date: Date = .now) {
        drop(friendID, at: date)
        let reportID = "frp_\(ULID.make(at: date))"
        Outbox.enqueue(.reportFriend, recordID: "\(friendID):\(reportID):\(reason.rawValue)", in: context, at: date)
        commit("friends.report")
    }

    /// Takes the friend off the phone's copy: the tab, their workouts, their page and their photo.
    private func drop(_ friendID: String, at date: Date) {
        if let state = state() {
            var tab = state.tab
            let planned = tab.people.first { $0.athleteID == friendID }?.week?.planned
            tab.people.removeAll { $0.athleteID == friendID }
            tab.asks?.removeAll { $0.athleteID == friendID }
            tab.latest.removeAll { $0.athleteID == friendID }
            tab.week = tab.week?.without(friendID, planned: planned)
            tab.strength = tab.strength.map { board in
                var kept = board
                kept.rows.removeAll { $0.athleteID == friendID }
                return kept
            }.filter { board in board.rows.contains { !$0.me } }
            tab.together = tab.together?.without(friendID)
            state.apply(tab, at: date)
            state.apply(state.leaderboard?.without(friendID))
            state.apply(state.automatic.without(friendID))
        }
        if let page = pageState(of: friendID) { context.delete(page) }
        dropLifts(of: friendID, at: date)
        Diagnostics.attempt {
            try context.delete(model: FriendPhotoState.self, where: #Predicate { $0.id == friendID })
        }
    }

    func pageState(of friendID: String) -> FriendPageState? {
        var descriptor = FetchDescriptor<FriendPageState>(predicate: #Predicate { $0.id == friendID })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    func insertState(at date: Date) -> FriendsState {
        let made = FriendsState(at: date)
        context.insert(made)
        return made
    }

    func commit(_ area: String) {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save Friends: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: area)
        }
    }
}
