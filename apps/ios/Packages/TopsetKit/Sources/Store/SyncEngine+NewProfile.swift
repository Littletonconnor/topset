import APIClient
import Contracts
import Foundation
import SwiftData

/// A new lifter's profile, ahead of the pass that sends everything.
extension SyncEngine {
    /// Sends the profile now when it still waits. A friend's link opened right after sign-up needs one on the
    /// server, which a pass two seconds away hasn't sent, and without it the server answers as if the link were
    /// dead. The change stays in the outbox: the pass sends it again and clears it. A failure leaves the friend
    /// request to say what is wrong.
    func sendWaitingProfile(using api: TopsetAPI, athleteID: AthleteID) async {
        let kind = OutboxEntry.Kind.putProfile.rawValue
        let waiting = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.kindRaw == kind })
        guard let entry = Diagnostics.attempt({ try ModelContext(modelContainer).fetch(waiting) })?.first else {
            return
        }
        do {
            try await send(entry, using: api, athleteID: athleteID, now: .now)
            Diagnostics.note("profile sent ahead of a friend request", area: "sync")
        } catch {
            guard !Outbox.isCancellation(error) else { return }
            Diagnostics.report(error, area: "sync.profile-ahead")
        }
    }
}
