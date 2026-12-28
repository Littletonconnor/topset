import APIClient
import Contracts
import Foundation

/// A phone that holds a lifter's training and not their session.
extension SupabaseSignIn {
    /// The account whose session this phone kept; nil without one, which asks a lifter who has an account to sign
    /// in again.
    func keptAccount() async -> AthleteID? {
        // Woken before the phone was first unlocked: the session is there and can't be read yet.
        while await account.isLocked {
            guard (try? await Task.sleep(for: .seconds(2))) != nil else { return nil }
        }
        if let user = await account.userID, let id = AthleteID(accountID: user) { return id }
        // The session stays on the phone it was made on, so a new iPhone brings the workouts without it.
        if !needsAccount() {
            sync.status = .needsSignIn
            Diagnostics.note("opened without a session", area: "auth")
        }
        return nil
    }
}
