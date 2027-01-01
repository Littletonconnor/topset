import Contracts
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
    /// A person has to be asking before a code is emailed: send again with the check's answer. Shown when the
    /// check itself didn't finish.
    case needsCheck
    /// No network. Signing in needs it once; after that Topset works offline.
    case offline
    /// The training on this phone belongs to another account: how that one signs in, and its email.
    case otherAccount(Athlete.SignIn, email: String?)
    /// The passkey belongs to no account any more.
    case unknownPasskey
    /// Anything else the server or Apple reported.
    case failed
}

/// The account side of signing in: one door for new and returning lifters.
/// `SupabaseSignIn` runs it in the app; `OnDeviceSignIn` stands in for
/// previews and tests, so onboarding works without a server.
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

    /// The lifter's id on the server once signed in, so the record onboarding
    /// makes carries the same id. Nil before sign-in, and for the stand-in.
    var athleteID: AthleteID? { get }

    /// The page that checks a person is asking, opened when `sendCode` throws `.needsCheck`. Nil for the stand-in.
    var checkPage: URL? { get }

    /// Emails a code. Creates the account on first use. `proof` is the answer `checkPage` gave, good for one email.
    func sendCode(to email: String, proof: String?) async throws(SignInError)

    /// Checks the code that `sendCode(to:)` sent to `email`.
    func verify(code: String, email: String) async throws(SignInError)

    /// Exchanges Sign in with Apple's identity token for a Topset session.
    /// `nonce` is the raw nonce whose hash the Apple request carried.
    func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError)

    /// Asks for what a passkey signs to sign in. `proof` is the answer `checkPage` gave.
    func passkeyChallenge(proof: String?) async -> PasskeyOffer

    /// Offers the passkeys on this phone and signs in with the one chosen. Nil, with nothing shown, when there are
    /// none, and when the person closes the sheet to type their email.
    func signIn(signing challenge: PasskeyChallenge) async throws(SignInError) -> PasskeyAccount?

    /// Reads what is turned on for everyone, for a lifter with no account. Changes nothing when it can't.
    func readSwitches() async

    /// Forgets the session on this phone, as deleting the account does.
    func signOut()
}

/// Whether a passkey can be asked for.
public enum PasskeyOffer: Equatable, Sendable {
    /// Passkeys are off, or sign-in can't be reached.
    case none
    /// A person has to be asking: ask again with the check's answer.
    case needsCheck
    case challenge(PasskeyChallenge)
}

/// The account a passkey opened.
public struct PasskeyAccount: Equatable, Sendable {
    public let email: String?

    public init(email: String?) {
        self.email = email
    }
}

/// A service with no passkeys.
extension SignInService {
    public func passkeyChallenge(proof: String?) async -> PasskeyOffer { .none }
    public func signIn(signing challenge: PasskeyChallenge) async throws(SignInError) -> PasskeyAccount? { nil }
}

/// The stand-in for previews and tests: sends nothing and accepts any six
/// or eight digits, so the whole flow runs without a server.
@MainActor
public final class OnDeviceSignIn: SignInService {
    public let sendsEmail = false
    public let athleteID: AthleteID? = nil

    public init() {}

    public let checkPage: URL? = nil

    public func sendCode(to email: String, proof: String?) async throws(SignInError) {}

    public func verify(code: String, email: String) async throws(SignInError) {
        guard code.count == 6 || code.count == 8, code.allSatisfy({ $0.isASCII && $0.isNumber }) else {
            throw .wrongCode
        }
    }

    public func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError) {}

    public func readSwitches() async {}

    public func signOut() {}
}
