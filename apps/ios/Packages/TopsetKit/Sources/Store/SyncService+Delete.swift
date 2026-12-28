import APIClient
import Foundation
import os

/// Deleting on the server.
extension SyncService {
    /// Why deleting on the server didn't happen. Nothing on the phone changes.
    /// The delete calls return it rather than throw, so a screen shows it as is.
    public enum DeleteFailure: Error, Equatable, Sendable {
        /// No network or the server is down: try again in a moment.
        case offline
        /// The session ended: sign in again first.
        case needsSignIn
        /// The server refused.
        case failed
    }

    /// Deletes the account on the server: every row, every AI connection and
    /// the sign-in. Sync stops first so no pass sends anything back. With no
    /// account on this phone there is nothing to send. Nil when it went through.
    /// - Parameter appleCode: a fresh Sign in with Apple code, for a lifter who
    ///   signed in with Apple: the server ends Apple's grant with it first.
    ///   A refusal there never stops the delete.
    public func deleteAccount(appleCode: String? = nil) async -> DeleteFailure? {
        let failure = await deleteOnServer(area: "sync.delete-account") { api in
            if let appleCode {
                do {
                    try await api.revokeAppleSignIn(authorizationCode: appleCode)
                } catch {
                    Diagnostics.report(error, area: "sync.apple-revoke")
                }
            }
            try await api.deleteAccount()
        }
        if failure == nil { configuration = nil }
        return failure
    }

    /// Deletes every workout, program, draft, note, report and metric on the
    /// server; the account, settings, gyms and AI connections stay. Sync stops
    /// first so no pass sends a workout back. Nil when it went through.
    public func deleteAllData() async -> DeleteFailure? {
        await deleteOnServer(area: "sync.delete-data") { try await $0.deleteAllData() }
    }

    private func deleteOnServer(
        area: StaticString, _ call: (TopsetAPI) async throws -> Void
    ) async -> DeleteFailure? {
        // An account without a session here is still on the server: never say it is gone.
        guard let configuration else { return needsSignIn ? .needsSignIn : nil }
        await stopPass()
        filing?.cancel()
        await filing?.value
        do {
            try await call(try await configuration.api())
            Diagnostics.note("deleted on the server", area: area)
            return nil
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
            return .needsSignIn
        } catch AuthError.offline, APIError.unavailable(_), APIError.notHTTP {
            return .offline
        } catch {
            SyncEngine.log.error("Could not delete on the server: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "\(area)")
            return .failed
        }
    }
}
