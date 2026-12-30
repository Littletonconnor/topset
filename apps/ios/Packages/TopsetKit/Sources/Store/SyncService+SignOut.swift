import Foundation

/// What signing out would leave behind, so the question can say so first.
extension SyncService {
    public struct SignOutCheck: Equatable, Sendable {
        /// Changes that haven't reached the account, after one last try.
        public var unsent: Int
        /// False when this phone never had an account, so nothing is backed up.
        public var hasAccount: Bool
        /// The account's session has ended here, so nothing can be sent before signing in again.
        public var needsSignIn: Bool

        public init(unsent: Int, hasAccount: Bool, needsSignIn: Bool = false) {
            self.unsent = unsent
            self.hasAccount = hasAccount
            self.needsSignIn = needsSignIn
        }
    }

    /// Sends everything still waiting, then counts what didn't go. Returns
    /// within a pass's time: offline it fails fast and counts every change.
    public func checkBeforeSignOut() async -> SignOutCheck {
        let hasAccount = configuration != nil
        if hasAccount {
            isLeaving = true
            defer { isLeaving = false }
            await syncNow()
            exchangeFiles()
            // A phone still fetching a year of routes doesn't hold the lifter here.
            let limit = Task {
                guard (try? await Task.sleep(for: .seconds(15))) != nil else { return }
                filing?.cancel()
            }
            await filing?.value
            limit.cancel()
        }
        var unsent = await engine.waitingCount()
        waitingWhenAsked = unsent
        if hasAccount {
            unsent += await keptChanges(rows: true).count
            unsent += await unsentFiles()
        }
        Diagnostics.note("checked before sign-out", area: "sync", ["unsent": .int(unsent)])
        return SignOutCheck(unsent: unsent, hasAccount: hasAccount || needsSignIn, needsSignIn: needsSignIn)
    }

    /// Something was logged since the check, from the Lock Screen, Siri or the Watch, and still waits.
    public func hasMoreToSend() async -> Bool { await engine.waitingCount() > waitingWhenAsked }
}
