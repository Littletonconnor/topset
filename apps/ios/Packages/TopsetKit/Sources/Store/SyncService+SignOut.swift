import Foundation

/// What signing out would leave behind, so the question can say so first.
extension SyncService {
    public struct SignOutCheck: Equatable, Sendable {
        /// Changes that haven't reached the account, after one last try.
        public var unsent: Int
        /// False when this phone never had an account, so nothing is backed up.
        public var hasAccount: Bool

        public init(unsent: Int, hasAccount: Bool) {
            self.unsent = unsent
            self.hasAccount = hasAccount
        }
    }

    /// Sends everything still waiting, then counts what didn't go. Returns
    /// within a pass's time: offline it fails fast and counts every change.
    public func checkBeforeSignOut() async -> SignOutCheck {
        let hasAccount = configuration != nil
        if hasAccount { await syncNow() }
        let unsent = await engine.waitingCount()
        Diagnostics.note("checked before sign-out", area: "sync", ["unsent": .int(unsent)])
        return SignOutCheck(unsent: unsent, hasAccount: hasAccount)
    }
}
