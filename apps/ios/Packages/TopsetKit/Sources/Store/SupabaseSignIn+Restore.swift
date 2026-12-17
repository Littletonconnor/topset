import APIClient
import Contracts
import Foundation

/// Opening the app signed in.
extension SupabaseSignIn {
    /// Picks up the session kept from last time and starts sync with it.
    ///
    /// The Keychain outlives the app, so a phone reinstalled, or one whose
    /// database had to be set aside, opens signed in with no lifter on it.
    /// Then the account is read first, as at sign-in, so the lifter comes
    /// back with their profile and workouts instead of running setup over
    /// them. Offline, it tries a few times, then starts sync anyway.
    public func restore(retryAfter waits: [Duration] = [.seconds(2), .seconds(10), .seconds(30)]) async {
        guard let user = await account.userID, let id = AthleteID(accountID: user) else { return }
        guard Profile(context: sync.container.mainContext).current() == nil else {
            connect(id)
            return
        }
        var pending = waits[...]
        while true {
            do {
                let token = try await account.accessToken()
                let restored = try await Self.lookUp(
                    TopsetAPI(baseURL: backend.api, token: token, transport: transport))
                connect(id)
                guard let restored, Profile(context: sync.container.mainContext).current() == nil else { return }
                let email = await account.email
                sync.welcomeBack(
                    restored, account: Profile.Account(email: email, appleUserID: nil, athleteID: id),
                    signIn: Self.method(of: token))
                Diagnostics.note("account restored at launch", area: "auth")
                return
            } catch AuthError.signedOut, APIError.unauthorized {
                // The session ended while the app was away: sign-in will look the account up.
                return
            } catch {
                guard let wait = pending.popFirst() else {
                    Diagnostics.report(error, area: "auth.restore-at-launch")
                    connect(id)
                    return
                }
                // Sleep fails only when the launch is cancelled: then start sync as before, with nothing to report.
                try? await Task.sleep(for: wait)
                guard !Task.isCancelled else {
                    connect(id)
                    return
                }
            }
        }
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
