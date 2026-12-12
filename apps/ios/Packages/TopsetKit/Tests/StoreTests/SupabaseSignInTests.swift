import APIClient
import Contracts
import Foundation
import Synchronization
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@MainActor
@Suite("Supabase sign-in")
struct SupabaseSignInTests {
    /// Answers every request with one status and body.
    final class Answer: HTTPTransport {
        let status: Int
        let body: Data

        init(status: Int = 200, body: String) {
            self.status = status
            self.body = Data(body.utf8)
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else { throw APIError.notHTTP }
            return (body, response)
        }
    }

    final class MemoryVault: SessionVault {
        let stored = Mutex<AuthSession?>(nil)
        func load() -> AuthSession? { stored.withLock { $0 } }
        func save(_ session: AuthSession) { stored.withLock { $0 = session } }
        func clear() { stored.withLock { $0 = nil } }
    }

    static let session = """
        {"access_token":"at-1","expires_in":3600,"refresh_token":"rt-1",
        "user":{"id":"8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c","email":"dana@example.com"}}
        """

    let sync: SyncService
    let vault = MemoryVault()

    init() throws {
        sync = SyncService(container: try TopsetStore.makeContainer(inMemory: true))
    }

    func signIn(_ transport: any HTTPTransport) throws -> SupabaseSignIn {
        let backend = try #require(Backend.production)
        return SupabaseSignIn(backend: backend, sync: sync, vault: vault, transport: transport)
    }

    @Test("a right code signs in under the server's athlete id and starts sync")
    func verify() async throws {
        let signIn = try signIn(Answer(body: Self.session))
        try await signIn.verify(code: "418207", email: "dana@example.com")
        #expect(signIn.athleteID?.rawValue == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(sync.configuration?.athleteID == signIn.athleteID)
        #expect(vault.load()?.refreshToken == "rt-1")
    }

    @Test("a wrong code says so and signs no one in")
    func wrongCode() async throws {
        let signIn = try signIn(Answer(status: 403, body: #"{"error_code":"otp_expired"}"#))
        await #expect(throws: SignInError.wrongCode) {
            try await signIn.verify(code: "000000", email: "dana@example.com")
        }
        #expect(signIn.athleteID == nil)
        #expect(sync.configuration == nil)
    }

    @Test("Apple without an identity token fails before the network")
    func appleWithoutToken() async throws {
        let signIn = try signIn(Answer(body: Self.session))
        await #expect(throws: SignInError.failed) { try await signIn.signInWithApple(identityToken: nil, nonce: nil) }
    }

    @Test("signing out stops sync and forgets the account")
    func signOut() async throws {
        let signIn = try signIn(Answer(body: Self.session))
        try await signIn.signInWithApple(identityToken: Data("apple-jwt".utf8), nonce: "raw")
        signIn.signOut()
        #expect(signIn.athleteID == nil)
        #expect(sync.configuration == nil)
    }

    @Test("signing in right after signing out keeps the new session")
    func signInAfterSignOut() async throws {
        let signIn = try signIn(Answer(body: Self.session))
        try await signIn.verify(code: "418207", email: "dana@example.com")
        signIn.signOut()
        try await signIn.verify(code: "418207", email: "dana@example.com")
        await Task.yield()
        #expect(vault.load()?.refreshToken == "rt-1")
        #expect(sync.configuration != nil)
    }

    @Test("a kept session starts sync at launch")
    func restore() async throws {
        let first = try signIn(Answer(body: Self.session))
        try await first.verify(code: "418207", email: "dana@example.com")
        sync.configuration = nil
        let next = try signIn(Answer(body: "{}"))
        await next.restore()
        #expect(next.athleteID?.rawValue == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(sync.configuration != nil)
    }
}
