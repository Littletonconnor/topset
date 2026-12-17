import APIClient
import Foundation
import SwiftData
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Opening the app signed in: a phone reinstalled while signed in (the
/// Keychain outlives the app) or whose database was set aside has no lifter
/// on it, so the account is read before sync starts.
@MainActor
@Suite("Supabase sign-in at launch")
struct SupabaseSignInRestoreTests {
    typealias Answer = SupabaseSignInTests.Answer

    let sync: SyncService
    let vault = SupabaseSignInTests.MemoryVault()

    init() throws {
        sync = SyncService(
            container: try TopsetStore.makeContainer(inMemory: true),
            defaults: UserDefaults(suiteName: "launch-\(UUID().uuidString)") ?? .standard)
    }

    func signIn(_ transport: any HTTPTransport) throws -> SupabaseSignIn {
        let backend = try #require(Backend.production)
        return SupabaseSignIn(backend: backend, sync: sync, vault: vault, transport: transport)
    }

    /// A session already in the Keychain, as on a phone reinstalled while signed in.
    func keptSession(token: String = "at-1") {
        vault.save(
            AuthSession(
                accessToken: token, refreshToken: "rt-1", expiresAt: .now.addingTimeInterval(3600),
                userID: "8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c", email: "dana@example.com"))
    }

    @Test("a phone reinstalled while signed in brings the lifter back, rather than running setup over them")
    func reinstalled() async throws {
        keptSession()
        let transport = Answer(
            body: "{}",
            api: ["/v1/me": (200, SupabaseSignInTests.profile), "/v1/gyms": (200, SupabaseSignInTests.gyms)])
        let signIn = try signIn(transport)
        await signIn.restore(retryAfter: [])
        let athlete = try #require(Profile(context: sync.container.mainContext).current())
        #expect(athlete.id == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(athlete.setupStep == nil)
        #expect(athlete.email == "dana@example.com")
        #expect(athlete.gyms.map(\.name) == ["Garage"])
        #expect(sync.configuration != nil)
    }

    @Test("a phone with its lifter on it starts sync at launch without reading the account")
    func lifterOnPhone() async throws {
        keptSession()
        sync.container.mainContext.insert(Athlete(id: "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC"))
        try sync.container.mainContext.save()
        let transport = Answer(body: "{}", api: ["/v1/me": (200, SupabaseSignInTests.profile)])
        let signIn = try signIn(transport)
        await signIn.restore(retryAfter: [])
        #expect(!transport.sent.withLock { $0 }.contains("/v1/me"))
        #expect(sync.configuration != nil)
    }

    @Test("offline at launch with no lifter on the phone, sync still starts after the tries")
    func reinstalledOffline() async throws {
        keptSession()
        let signIn = try signIn(Answer(body: "{}", api: ["/v1/me": (503, "{}")]))
        await signIn.restore(retryAfter: [.milliseconds(1)])
        #expect(Profile(context: sync.container.mainContext).current() == nil)
        #expect(sync.configuration != nil)
    }

    @Test("the sign-in method comes from the token's provider")
    func methodFromToken() {
        func token(_ payload: String) -> String {
            let body = Data(payload.utf8).base64EncodedString()
                .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
            return "header.\(body).signature"
        }
        #expect(SupabaseSignIn.method(of: token(#"{"app_metadata":{"provider":"apple"}}"#)) == .apple)
        #expect(SupabaseSignIn.method(of: token(#"{"app_metadata":{"provider":"email"}}"#)) == .email)
        #expect(SupabaseSignIn.method(of: "at-1") == .email)
    }
}
