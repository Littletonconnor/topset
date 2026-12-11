import Foundation

/// What can go wrong while signing in. Screens turn each case into one line of
/// copy; none of them is a blocking alert.
public enum SignInError: Error, Equatable, Sendable {
    /// The code doesn't match the newest one sent.
    case wrongCode
    /// The code was right but too old (codes last 10 minutes).
    case expiredCode
    /// A new code was asked for within a minute of the last one.
    case tooSoon
    /// No network. Signing in needs it once; after that Topset works offline.
    case offline
    /// Anything else the server or Apple reported.
    case failed
}

/// The account side of signing in: one door for new and returning lifters.
/// Supabase Auth runs it once the app is connected. Until then
/// `OnDeviceSignIn` stands in, so onboarding works without a server.
///
/// This is the one place a screen waits on the network, because an account
/// cannot be made offline. Every other screen writes locally.
///
/// Every call returns or throws within 15 seconds: an implementation that
/// reaches the network gives up then and throws `.offline`, so a sign-in
/// screen never waits longer than that.
@MainActor
public protocol SignInService: AnyObject {
    /// False while no email is really sent, so the code screen can say so.
    var sendsEmail: Bool { get }

    /// Emails a 6-digit code. Creates the account on first use.
    func sendCode(to email: String) async throws(SignInError)

    /// Checks the code that `sendCode(to:)` sent to `email`.
    func verify(code: String, email: String) async throws(SignInError)

    /// Exchanges Sign in with Apple's identity token for a Topset session.
    func signInWithApple(identityToken: Data?) async throws(SignInError)
}

/// The stand-in until Supabase Auth is connected: sends nothing and accepts
/// any six digits, so the whole flow can be tried on a phone today.
@MainActor
public final class OnDeviceSignIn: SignInService {
    public let sendsEmail = false

    public init() {}

    public func sendCode(to email: String) async throws(SignInError) {}

    public func verify(code: String, email: String) async throws(SignInError) {
        guard code.count == 6, code.allSatisfy({ $0.isASCII && $0.isNumber }) else { throw .wrongCode }
    }

    public func signInWithApple(identityToken: Data?) async throws(SignInError) {}
}
