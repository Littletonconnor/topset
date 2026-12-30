import APIClient
import Foundation
import SwiftData
import Synchronization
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
        let backend = try #require(SupabaseSignInTests.backend)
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
        #expect(athlete.basicsAnswered)
        #expect(athlete.email == "dana@example.com")
        #expect(athlete.gyms.map(\.name) == ["Garage"])
        #expect(sync.configuration != nil)
    }

    @Test("a phone with its lifter on it starts sync at launch without reading the account")
    func lifterOnPhone() async throws {
        keptSession()
        let athlete = Athlete(id: "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        athlete.signInRaw = Athlete.SignIn.email.rawValue
        sync.container.mainContext.insert(athlete)
        try sync.container.mainContext.save()
        let transport = Answer(body: "{}", api: ["/v1/me": (200, SupabaseSignInTests.profile)])
        let signIn = try signIn(transport)
        await signIn.restore(retryAfter: [])
        #expect(!transport.sent.withLock { $0 }.contains("/v1/me"))
        #expect(sync.configuration != nil)
    }

    @Test("offline at launch with no lifter on the phone, sync stays off so nothing goes over the account")
    func reinstalledOffline() async throws {
        keptSession()
        let signIn = try signIn(Answer(body: "{}", api: ["/v1/me": (503, "{}")]))
        await signIn.restore(retryAfter: [.milliseconds(1)])
        #expect(Profile(context: sync.container.mainContext).current() == nil)
        #expect(sync.configuration == nil)
    }

    @Test("setup finished while the account was being read is replaced by the account, and none of it is sent")
    func setupDuringRestore() async throws {
        keptSession()
        let context = sync.container.mainContext
        let made = Athlete(id: "ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ")
        made.signInRaw = Athlete.SignIn.device.rawValue
        context.insert(made)
        Outbox.enqueue(.putProfile, recordID: made.id, in: context)
        try context.save()
        let transport = Answer(
            body: "{}",
            api: ["/v1/me": (200, SupabaseSignInTests.profile), "/v1/gyms": (200, SupabaseSignInTests.gyms)])
        let signIn = try signIn(transport)
        await signIn.restore(retryAfter: [])
        let athlete = try #require(Profile(context: context).current())
        #expect(athlete.id == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(athlete.displayName == "Dana")
        #expect(athlete.hasAccount)
        let profileKey = "put_profile:ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ"
        let queued = try context.fetch(FetchDescriptor<OutboxEntry>()).map(\.key)
        #expect(!queued.contains(profileKey))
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

    @Test("a reinstalled phone opened in a long outage brings the lifter back once it is over, with no relaunch")
    func longOutage() async throws {
        keptSession()
        let up = Answer(
            body: "{}",
            api: ["/v1/me": (200, SupabaseSignInTests.profile), "/v1/gyms": (200, SupabaseSignInTests.gyms)])
        let transport = Recovering(downFor: 4, then: up)
        await (try signIn(transport)).restore(retryAfter: [.milliseconds(1)], thenEvery: .milliseconds(1))
        #expect(Profile(context: sync.container.mainContext).current()?.id == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(sync.configuration != nil)
    }

    /// Can't be reached for the first few tries, then answers as an account with training.
    private final class Recovering: HTTPTransport {
        private let left: Mutex<Int>
        private let up: Answer

        init(downFor tries: Int, then up: Answer) {
            left = Mutex(tries)
            self.up = up
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let isDown = left.withLock { left in
                left -= 1
                return left >= 0
            }
            if isDown { throw URLError(.cannotConnectToHost) }
            return try await up.send(request)
        }
    }
}
