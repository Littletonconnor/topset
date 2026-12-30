import APIClient
import Contracts
import Foundation
import SwiftData

/// Opening the app signed in.
extension SupabaseSignIn {
    /// Picks up the session kept from last time and starts sync with it.
    ///
    /// The Keychain outlives the app, so a phone reinstalled, or one whose
    /// database had to be set aside, opens signed in with no lifter of the
    /// account on it: none at all, or one made on the phone while this
    /// looked the account up. Then the account is read first, as at sign-in,
    /// and a returning lifter's profile and workouts replace whatever setup
    /// made, so nothing made on the phone is sent over them. Until the
    /// account can be read, sync stays off and the phone keeps every change.
    /// - Parameters:
    ///   - waits: how long to wait before each of the first tries again.
    ///   - interval: how often to go on trying after those, however long the outage; nil stops there.
    public func restore(
        retryAfter waits: [Duration] = [.seconds(2), .seconds(10), .seconds(30)], thenEvery interval: Duration? = nil
    ) async {
        guard let id = await keptAccount() else { return }
        guard needsAccount() else {
            connect(id)
            return
        }
        var pending = waits[...]
        while true {
            do {
                let token = try await account.accessToken()
                let restored = try await Self.lookUp(
                    TopsetAPI(baseURL: backend.api, token: token, transport: transport, onAnswer: Diagnostics.request))
                // Setup may have made a lifter meanwhile; one the account knows replaces it.
                if let restored, needsAccount() {
                    let email = await account.email
                    sync.welcomeBack(
                        restored, account: Profile.Account(email: email, appleUserID: nil, athleteID: id),
                        signIn: Self.method(of: token))
                    Diagnostics.note("account restored at launch", area: "auth")
                }
                connect(id)
                return
            } catch AuthError.signedOut, APIError.unauthorized {
                // The session ended while the app was away: sign-in will look the account up.
                return
            } catch {
                if pending.isEmpty { Diagnostics.report(error, area: "auth.restore-at-launch") }
                guard let wait = pending.popFirst() ?? interval else { return }
                // Sleep fails only when the launch is cancelled: then leave it to the next launch.
                try? await Task.sleep(for: wait)
                // Signed in by hand meanwhile: that read the account.
                guard !Task.isCancelled, athleteID == nil else { return }
            }
        }
    }

    /// True when the phone holds no lifter signed in to an account: none,
    /// or one made on the phone alone.
    func needsAccount() -> Bool {
        Profile(context: sync.container.mainContext).current()?.hasAccount != true
    }

    /// How the lifter signed in, read from the token's provider: Apple, or email.
    nonisolated static func method(of token: String) -> Athlete.SignIn {
        let parts = token.split(separator: ".")
        guard parts.count == 3 else { return .email }
        var payload = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
        guard let data = Data(base64Encoded: payload),
            let claims = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let metadata = claims["app_metadata"] as? [String: Any]
        else { return .email }
        return metadata["provider"] as? String == "apple" ? .apple : .email
    }
}
