import APIClient
import Contracts
import Foundation
import SwiftData

/// Signs in through Supabase Auth: an emailed code or Sign in with
/// Apple. Keeps the session in the Keychain and points sync at the Topset API
/// as soon as there is one, at sign-in or when the app opens signed in.
@MainActor
public final class SupabaseSignIn: SignInService {
    public let sendsEmail = true
    public private(set) var athleteID: AthleteID?

    let backend: Backend
    let api: AuthAPI
    let passkeySheet: any PasskeySheet
    let account: AccountSession
    let sync: SyncService
    let transport: any HTTPTransport
    /// The last sign-out still being written, so a sign-in right after it
    /// lands after it rather than being wiped by it.
    private var signingOut: Task<Void, Never>?

    /// - Parameters:
    ///   - vault: where the session is kept; the Keychain in the app.
    ///   - transport: the network; a stub in tests.
    ///   - passkeySheet: iOS's passkey sheets; a stub in tests.
    public init(
        backend: Backend,
        sync: SyncService,
        vault: any SessionVault = KeychainVault(),
        transport: any HTTPTransport = URLSessionTransport(waitsForConnectivity: false, timeout: 15),
        passkeySheet: any PasskeySheet = SystemPasskeySheet()
    ) {
        self.backend = backend
        self.sync = sync
        self.transport = transport
        self.passkeySheet = passkeySheet
        api = AuthAPI(issuer: backend.auth, publishableKey: backend.publishableKey, transport: transport)
        account = AccountSession(api: api, vault: vault)
    }

    public var checkPage: URL? { backend.signInCheck }

    public func sendCode(to email: String, proof: String?) async throws(SignInError) {
        let watch = Stopwatch()
        do throws(AuthError) {
            try await api.sendCode(to: email, proof: proof)
            Diagnostics.timing("code sent", area: "auth", watch.wait(budget: Budget.answer))
        } catch {
            throw SignInError(error)
        }
    }

    public func verify(code: String, email: String) async throws(SignInError) {
        let watch = Stopwatch()
        let session: AuthSession
        do throws(AuthError) {
            session = try await api.verify(code: code, email: email)
        } catch {
            throw SignInError(error)
        }
        try await keep(session, via: .email)
        Diagnostics.timing(
            "sign-in answered", area: "auth", watch.wait(budget: Budget.answer), ["method": .name("email")])
    }

    public func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError) {
        guard let identityToken, let token = String(data: identityToken, encoding: .utf8) else { throw .failed }
        let watch = Stopwatch()
        let session: AuthSession
        do throws(AuthError) {
            session = try await api.signInWithApple(identityToken: token, nonce: nonce)
        } catch {
            throw SignInError(error)
        }
        try await keep(session, via: .apple)
        Diagnostics.timing(
            "sign-in answered", area: "auth", watch.wait(budget: Budget.answer), ["method": .name("apple")])
    }

    /// Forgets the session on this phone at once, then ends it on Supabase
    /// so its refresh token stops working. Ending it there is best effort and
    /// never holds up a sign-in that follows. Offline, the refresh token stays
    /// valid on Supabase, but no phone holds it any more.
    public func signOut() {
        athleteID = nil
        sync.configuration = nil
        sync.status = .waitingForAccount
        signingOut = Task { [account, api] in
            guard let ended = await account.signOut() else { return }
            Task { await Self.endOnServer(ended, api: api) }
        }
    }

    private nonisolated static func endOnServer(_ session: AuthSession, api: AuthAPI) async {
        do throws(AuthError) {
            try await api.signOut(session)
            Diagnostics.note("signed out on the server", area: "auth")
        } catch {
            Diagnostics.report(error, area: "auth.sign-out")
        }
    }

    /// Keeps the session, then reads what the account already holds. A
    /// returning lifter comes back with their profile, settings and gyms,
    /// and their workouts follow. When the account can't be
    /// read, the session is dropped and sign-in fails, rather than a new
    /// profile replacing the one on the server. A lifter whose training is on
    /// this phone gets in all the same: there is nothing to bring back.
    func keep(_ session: AuthSession, via method: Athlete.SignIn) async throws(SignInError) {
        guard let id = AthleteID(accountID: session.userID) else { throw .failed }
        // The lifter whose training is here. Another account's would mix with it, so only theirs gets in.
        let lifter = Profile(context: sync.container.mainContext).current().flatMap { $0.hasAccount ? $0 : nil }
        if let lifter, lifter.id != id.rawValue {
            Diagnostics.note("another account refused", area: "auth")
            Task { [api] in await Self.endOnServer(session, api: api) }
            throw .otherAccount(lifter.signIn, email: lifter.email)
        }
        await signingOut?.value
        signingOut = nil
        await account.signedIn(session)
        let api = TopsetAPI(
            baseURL: backend.api, token: session.accessToken, transport: transport, onAnswer: Diagnostics.request)
        // Read beside the account, so a new lifter who pays sees what it costs before Today, not after.
        async let switches = Self.switches { try await api.features() }
        let restored: ReturningLifter?
        do {
            restored = try await Self.lookUp(api)
        } catch let error as APIError where lifter != nil && error.isRetryable {
            restored = nil
        } catch {
            _ = await account.signOut()
            throw SignInError(lookingUp: error)
        }
        if let list = await switches { FeatureSwitches.shared.take(list) }
        connect(id)
        // Signing in again: everything is here already, with changes the account hasn't seen.
        guard let restored, lifter == nil else { return }
        sync.welcomeBack(
            restored, account: Profile.Account(email: session.email, appleUserID: nil, athleteID: id), signIn: method)
    }

    /// The profile, settings and gyms on the server, or nil for a new lifter.
    nonisolated static func lookUp(_ api: TopsetAPI) async throws -> ReturningLifter? {
        guard let profile = try await api.profile() else { return nil }
        async let settings = api.settings()
        async let gyms = api.gyms()
        return try await ReturningLifter(profile: profile, settings: settings, gyms: gyms)
    }

    func connect(_ id: AthleteID) {
        athleteID = id
        sync.configuration = SyncConfiguration(baseURL: backend.api, account: account, athleteID: id)
    }
}

extension SignInError {
    /// Reading the account after sign-in failed: offline, or anything else.
    init(lookingUp error: any Error) {
        switch error {
        case APIError.unavailable, APIError.notHTTP: self = .offline
        default:
            Diagnostics.report(error, area: "auth.restore")
            self = .failed
        }
    }

    /// What a sign-in screen says for each of Supabase's refusals.
    init(_ error: AuthError) {
        switch error {
        case .wrongCode: self = .wrongCode
        case .tooSoon: self = .tooSoon
        case .needsCheck: self = .needsCheck
        case .unknownPasskey: self = .unknownPasskey
        case .offline: self = .offline
        case .signedOut, .failed: self = .failed
        }
    }
}
