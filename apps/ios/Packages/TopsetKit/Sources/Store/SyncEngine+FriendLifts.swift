import APIClient
import Contracts
import Foundation
import SwiftData

/// Friends on one lift, read when a friend's page of it opens.
extension SyncEngine {
    /// Reads friends' last 6 months on the lift into the phone, so the page draws from it.
    func pullFriendLifts(_ exerciseID: String, using api: TopsetAPI, now: Date) async throws {
        let lifts = try await api.friendLifts(exerciseID)
        var descriptor = FetchDescriptor<FriendLiftsState>(predicate: #Predicate { $0.id == exerciseID })
        descriptor.fetchLimit = 1
        if let stored = Diagnostics.attempt({ try modelContext.fetch(descriptor) })?.first {
            stored.apply(lifts, at: now)
        } else {
            modelContext.insert(FriendLiftsState(lifts, at: now))
        }
        save()
    }

    /// Drops what the phone keeps of friends who left, or stopped showing the lift.
    func pruneFriendLifts(to tab: FriendsTabRecord, now: Date) {
        let shown = Dictionary(uniqueKeysWithValues: tab.people.map { ($0.athleteID, Set($0.lifts)) })
        for stored in Diagnostics.attempt({ try modelContext.fetch(FetchDescriptor<FriendLiftsState>()) }) ?? [] {
            guard var lifts = stored.lifts else { continue }
            let kept = lifts.friends.filter { shown[$0.athleteID]?.contains(lifts.exerciseID) == true }
            guard kept.count < lifts.friends.count else { continue }
            lifts.friends = kept
            stored.apply(lifts, at: now)
        }
        // Off the phone at once, before the reads after this one that can fail.
        if modelContext.hasChanges { save() }
    }
}
