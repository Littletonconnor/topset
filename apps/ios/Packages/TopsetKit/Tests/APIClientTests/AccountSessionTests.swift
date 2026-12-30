import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("Account session")
struct AccountSessionTests {
    final class MemoryVault: SessionVault {
        let stored: Mutex<AuthSession?>

        init(_ session: AuthSession? = nil) {
            stored = Mutex(session)
        }

        func load() -> AuthSession? { stored.withLock { $0 } }
        func save(_ session: AuthSession) { stored.withLock { $0 = session } }
        func clear() { stored.withLock { $0 = nil } }
    }

    final class CountingVault: SessionVault {
        let loads = Mutex(0)
        func load() -> AuthSession? {
            loads.withLock { $0 += 1 }
            return nil
        }
        func save(_ session: AuthSession) {}
        func clear() {}
    }

    static let now = Date(timeIntervalSince1970: 1_796_000_000)

    func session(expiringIn seconds: TimeInterval, refresh: String = "rt-0") -> AuthSession {
        AuthSession(
            accessToken: "at-0",
            refreshToken: refresh,
            expiresAt: Self.now.addingTimeInterval(seconds),
            userID: "8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c",
            email: nil
        )
    }

    func account(_ transport: any HTTPTransport, vault: any SessionVault) throws -> AccountSession {
        let api = AuthAPI(
            issuer: try #require(AuthAPITests.issuer), publishableKey: "sb_publishable_test", transport: transport
        )
        return AccountSession(api: api, vault: vault, now: { Self.now })
    }

    @Test("a fresh token is used as it is")
    func fresh() async throws {
        let stub = AuthAPITests.Stub()
        let account = try account(stub, vault: MemoryVault(session(expiringIn: 3000)))
        #expect(try await account.accessToken() == "at-0")
        #expect(stub.last == nil)
    }

    @Test("a token about to run out is refreshed and kept")
    func refreshes() async throws {
        let vault = MemoryVault(session(expiringIn: 30))
        let account = try account(AuthAPITests.Stub(body: AuthAPITests.tokenAnswer), vault: vault)
        #expect(try await account.accessToken() == "at-1")
        #expect(vault.load()?.refreshToken == "rt-1")
    }

    @Test("signing out forgets the session and hands it back to end on the server")
    func signOut() async throws {
        let vault = MemoryVault(session(expiringIn: 3000))
        let account = try account(AuthAPITests.Stub(), vault: vault)
        #expect(await account.signOut()?.refreshToken == "rt-0")
        #expect(vault.load() == nil)
        #expect(await account.userID == nil)
        #expect(await account.signOut() == nil)
    }

    @Test("an ended session signs out")
    func ended() async throws {
        let vault = MemoryVault(session(expiringIn: 30))
        let stub = AuthAPITests.Stub(status: 400, body: #"{"error_code":"refresh_token_not_found"}"#)
        let account = try account(stub, vault: vault)
        await #expect(throws: AuthError.signedOut) { try await account.accessToken() }
        #expect(vault.load() == nil)
        #expect(await account.userID == nil)
    }

    @Test("no network keeps the session for later")
    func offline() async throws {
        let vault = MemoryVault(session(expiringIn: 30))
        let account = try account(AuthAPITests.Offline(), vault: vault)
        await #expect(throws: AuthError.offline) { try await account.accessToken() }
        #expect(vault.load() != nil)
    }

    @Test("the vault is read on first use, not when the session is made")
    func lazy() async throws {
        let vault = CountingVault()
        let account = try account(AuthAPITests.Stub(), vault: vault)
        #expect(vault.loads.withLock { $0 } == 0)
        _ = await account.userID
        _ = await account.userID
        #expect(vault.loads.withLock { $0 } == 1)
    }

    @Test("no one signed in has no token")
    func nobody() async throws {
        let account = try account(AuthAPITests.Stub(), vault: MemoryVault())
        await #expect(throws: AuthError.signedOut) { try await account.accessToken() }
    }

    @Test("signing in keeps the session in the vault")
    func signsIn() async throws {
        let vault = MemoryVault()
        let account = try account(AuthAPITests.Stub(), vault: vault)
        await account.signedIn(session(expiringIn: 3000))
        #expect(vault.load()?.accessToken == "at-0")
        #expect(try await account.accessToken() == "at-0")
    }

    @Test("a token in its last half hour is swapped behind the one in hand")
    func refreshesEarly() async throws {
        let vault = MemoryVault(session(expiringIn: 1700))
        let account = try account(AuthAPITests.Stub(body: AuthAPITests.tokenAnswer), vault: vault)
        #expect(try await account.accessToken() == "at-0")
        while vault.load()?.refreshToken != "rt-1" { try await Task.sleep(for: .milliseconds(5)) }
        #expect(try await account.accessToken() == "at-1")
    }

    @Test("Supabase down in that half hour costs nothing: the token in hand goes on working, and is asked about once")
    func earlyRefreshFails() async throws {
        let vault = MemoryVault(session(expiringIn: 1700))
        let stub = AuthAPITests.Stub(status: 503)
        let account = try account(stub, vault: vault)
        #expect(try await account.accessToken() == "at-0")
        while stub.last == nil { try await Task.sleep(for: .milliseconds(5)) }
        try await Task.sleep(for: .milliseconds(20))
        #expect(try await account.accessToken() == "at-0")
        try await Task.sleep(for: .milliseconds(20))
        #expect(stub.sent.withLock { $0.count } == 1)
        #expect(vault.load()?.accessToken == "at-0")
    }
}
