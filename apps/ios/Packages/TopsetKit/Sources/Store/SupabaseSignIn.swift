import APIClient
import Contracts
import Foundation

/// Signs in through Supabase Auth: a 6-digit email code or Sign in with
/// Apple. Keeps the session in the Keychain and points sync at the Topset API
/// as soon as there is one, at sign-in or when the app opens signed in.
@MainActor
public final class SupabaseSignIn: SignInService {
    public let sendsEmail = true
    public private(set) var athleteID: AthleteID?

    private let backend: Backend
    private let api: AuthAPI
    private let account: AccountSession
    private let sync: SyncService
    /// The last sign-out still being written, so a sign-in right after it
    /// lands after it rather than being wiped by it.
    private var signingOut: Task<Void, Never>?

    /// - Parameters:
    ///   - vault: where the session is kept; the Keychain in the app.
    ///   - transport: the network; a stub in tests.
    public init(
        backend: Backend,
        sync: SyncService,
        vault: any SessionVault = KeychainVault(),
        transport: any HTTPTransport = URLSessionTransport(waitsForConnectivity: false, timeout: 15)
    ) {
        self.backend = backend
        self.sync = sync
        api = AuthAPI(issuer: backend.auth, publishableKey: backend.publishableKey, transport: transport)
        account = AccountSession(api: api, vault: vault)
    }

    /// Picks up the session kept from last time and starts sync with it.
    public func restore() async {
        guard let user = await account.userID, let id = AthleteID(accountID: user) else { return }
        connect(id)
    }

    public func sendCode(to email: String) async throws(SignInError) {
        do throws(AuthError) {
            try await api.sendCode(to: email)
        } catch {
            throw SignInError(error)
        }
    }

    public func verify(code: String, email: String) async throws(SignInError) {
        do throws(AuthError) {
            try await keep(api.verify(code: code, email: email))
        } catch {
            throw SignInError(error)
        }
    }

    public func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError) {
        guard let identityToken, let token = String(data: identityToken, encoding: .utf8) else { throw .failed }
        do throws(AuthError) {
            try await keep(api.signInWithApple(identityToken: token, nonce: nonce))
        } catch {
            throw SignInError(error)
        }
    }

    /// Forgets the session on this phone at once, then ends it on Supabase
    /// so its refresh token stops working. Ending it there is best effort and
    /// never holds up a sign-in that follows. Offline, the refresh token stays
    /// valid on Supabase, but no phone holds it any more.
    public func signOut() {
        athleteID = nil
        sync.configuration = nil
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

    private func keep(_ session: AuthSession) async throws(AuthError) {
        guard let id = AthleteID(accountID: session.userID) else { throw .failed }
        await signingOut?.value
        signingOut = nil
        await account.signedIn(session)
        connect(id)
    }

    private func connect(_ id: AthleteID) {
        athleteID = id
        sync.configuration = SyncConfiguration(baseURL: backend.api, account: account, athleteID: id)
    }
}

extension SignInError {
    /// What a sign-in screen says for each of Supabase's refusals.
    init(_ error: AuthError) {
        switch error {
        case .wrongCode: self = .wrongCode
        case .tooSoon: self = .tooSoon
        case .offline: self = .offline
        case .signedOut, .failed: self = .failed
        }
    }
}
