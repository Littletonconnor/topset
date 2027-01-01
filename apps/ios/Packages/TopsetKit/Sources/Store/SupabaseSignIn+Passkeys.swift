import APIClient
import Contracts
import Foundation

/// Signing in with a passkey: no email and no code, only Face ID.
extension SupabaseSignIn {
    public func passkeyChallenge(proof: String?) async -> PasskeyOffer {
        guard FeatureSwitches.shared.isOn(.passkeys) else { return .none }
        do throws(AuthError) {
            return .challenge(try await api.passkeyChallenge(proof: proof))
        } catch .needsCheck {
            return .needsCheck
        } catch {
            // Nobody asked for this yet, so there is nothing to say: the email is right there.
            Diagnostics.report(error, area: "auth.passkey-challenge")
            return .none
        }
    }

    public func signIn(signing challenge: PasskeyChallenge) async throws(SignInError) -> PasskeyAccount? {
        guard let signed = try await passkeySheet.sign(challenge) else { return nil }
        let watch = Stopwatch()
        let session: AuthSession
        do throws(AuthError) {
            session = try await api.signIn(signed, for: challenge)
        } catch {
            if error == .unknownPasskey { await passkeySheet.forget(signed.credentialID, domain: challenge.domain) }
            throw SignInError(error)
        }
        try await keep(session, via: .email)
        Diagnostics.timing(
            "sign-in answered", area: "auth", watch.wait(budget: Budget.answer), ["method": .name("passkey")])
        return PasskeyAccount(email: session.email)
    }
}
