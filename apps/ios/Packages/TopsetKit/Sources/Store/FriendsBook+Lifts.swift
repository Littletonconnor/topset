import Contracts
import Foundation
import SwiftData

/// Friends on one lift, for the switch in History.
extension FriendsBook {
    /// Friends who train the lift and show it, in the Friends screen's order. The lifter isn't among them.
    public func people(training exerciseID: String) -> [FriendRecord] {
        state()?.tab.people.filter { !$0.me && $0.lifts.contains(exerciseID) } ?? []
    }

    /// A friend's last 6 months on the lift as last read; nil before the first read.
    public func lift(_ exerciseID: String, of friendID: String) -> FriendLiftHistoryRecord? {
        var descriptor = FetchDescriptor<FriendLiftsState>(predicate: #Predicate { $0.id == exerciseID })
        descriptor.fetchLimit = 1
        let stored = Diagnostics.attempt { try context.fetch(descriptor) }?.first
        return stored?.lifts?.friends.first { $0.athleteID == friendID }
    }

    /// Takes the friend out of every lift the phone keeps.
    func dropLifts(of friendID: String, at date: Date) {
        for stored in Diagnostics.attempt({ try context.fetch(FetchDescriptor<FriendLiftsState>()) }) ?? [] {
            guard var lifts = stored.lifts, lifts.friends.contains(where: { $0.athleteID == friendID }) else {
                continue
            }
            lifts.friends.removeAll { $0.athleteID == friendID }
            stored.apply(lifts, at: date)
        }
    }
}
