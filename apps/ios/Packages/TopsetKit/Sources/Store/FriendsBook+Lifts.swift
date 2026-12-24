import Contracts
import Foundation
import SwiftData

/// Friends on one lift, for the switch in History.
extension FriendsBook {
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
