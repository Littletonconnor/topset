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
        if hasAccount {
            await syncNow()
            exchangeFiles()
            // A phone still fetching a year of photos doesn't hold the lifter here.
            let limit = Task {
                guard (try? await Task.sleep(for: .seconds(15))) != nil else { return }
                filing?.cancel()
            }
            await filing?.value
            limit.cancel()
        }
        var unsent = await engine.waitingCount()
        if hasAccount {
            unsent += KeptValues(defaults).changes(and: await engine.keptRows()).count
            unsent += await unsentFiles()
        }
        Diagnostics.note("checked before sign-out", area: "sync", ["unsent": .int(unsent)])
        return SignOutCheck(unsent: unsent, hasAccount: hasAccount)
    }
}
