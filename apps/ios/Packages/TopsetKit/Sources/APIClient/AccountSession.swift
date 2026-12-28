import Foundation

/// Where the signed-in session is kept between launches: the Keychain in the
/// app, memory in tests.
public protocol SessionVault: Sendable {
    func load() -> AuthSession?
    func save(_ session: AuthSession)
    func clear()
    /// True while the phone hasn't been unlocked since it started, when nothing kept can be read.
    var isLocked: Bool { get }
}

extension SessionVault {
    public var isLocked: Bool { false }
}

/// The phone's one signed-in account. Hands out an access token that is good
/// for at least another minute, refreshing first when it isn't. Refreshes are
/// one at a time, because each refresh token works once.
public actor AccountSession {
    private let api: AuthAPI
    private let vault: any SessionVault
    private let now: @Sendable () -> Date
    private var stored: AuthSession?
    /// False until the vault has been read, which happens on first use, off
    /// the main thread, so making a session costs launch nothing.
    private var loaded = false
    private var refreshing: Task<AuthSession, any Error>?

    public init(api: AuthAPI, vault: any SessionVault, now: @escaping @Sendable () -> Date = { .now }) {
        self.api = api
        self.vault = vault
        self.now = now
    }

    /// The signed-in session: the one kept in the vault until something replaces it.
    private var session: AuthSession? {
        get {
            if !loaded {
                stored = vault.load()
                loaded = true
            }
            return stored
        }
        set {
            stored = newValue
            loaded = true
        }
    }

    /// True while the kept session can't be read yet.
    public var isLocked: Bool { !loaded && vault.isLocked }

    /// The account's UUID, or nil when no one is signed in.
    public var userID: String? { session?.userID }

    /// The account's email, when it has one.
    public var email: String? { session?.email }

    /// Keeps a session that sign-in just returned.
    public func signedIn(_ session: AuthSession) {
        refreshing?.cancel()
        refreshing = nil
        self.session = session
        vault.save(session)
    }

    /// Forgets the session, on this phone only. Returns the session it held,
    /// so the caller can end it on Supabase too.
    @discardableResult
    public func signOut() -> AuthSession? {
        let ended = session
        refreshing?.cancel()
        refreshing = nil
        session = nil
        vault.clear()
        return ended
    }

    /// A token for the Topset API. Throws `.signedOut` when no one is signed
    /// in or the session has ended, `.offline` when a refresh couldn't reach
    /// Supabase (the session stays, to try again later).
    public func accessToken() async throws(AuthError) -> String {
        guard let current = session else { throw .signedOut }
        guard current.expires(within: 60, of: now()) else { return current.accessToken }
        let task = refreshing ?? Task { [api] in try await api.refresh(current.refreshToken) }
        refreshing = task
        do {
            let fresh = try await task.value
            refreshing = nil
            // A sign-in during the refresh wins over it.
            if session?.refreshToken == current.refreshToken {
                session = fresh
                vault.save(fresh)
            }
            return session?.accessToken ?? fresh.accessToken
        } catch {
            refreshing = nil
            let reason = error as? AuthError ?? .offline
            if reason == .signedOut, session?.refreshToken == current.refreshToken { signOut() }
            throw reason == .signedOut ? .signedOut : .offline
        }
    }
}
