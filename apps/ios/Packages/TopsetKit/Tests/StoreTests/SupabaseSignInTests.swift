import APIClient
import Contracts
import Foundation
import SwiftData
import Synchronization
import Testing
import Training

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@MainActor
@Suite("Supabase sign-in")
struct SupabaseSignInTests {
    /// Answers every sign-in request with one status and body, and Topset's
    /// own routes by path: a new lifter (404) unless `api` names an answer.
    final class Answer: HTTPTransport {
        let status: Int
        let body: Data
        let api: [String: (status: Int, body: String)]
        let sent = Mutex<[String]>([])

        init(status: Int = 200, body: String, api: [String: (status: Int, body: String)] = [:]) {
            self.status = status
            self.body = Data(body.utf8)
            self.api = api
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            let path = url.path()
            sent.withLock { $0.append(path) }
            var answer = (status: status, body: body)
            if path.hasPrefix("/v1/") {
                let routed = api[path] ?? (status: 404, body: #"{"error":"not_found"}"#)
                answer = (routed.status, Data(routed.body.utf8))
            }
            guard
                let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: nil)
            else { throw APIError.notHTTP }
            return (answer.body, response)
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

    /// An address that never answers: signing in starts a sync, and a test must not reach the real server.
    static let backend = Backend(
        api: "https://api.invalid", auth: "https://auth.invalid/auth/v1", publishableKey: "sb_publishable_test")

    let sync: SyncService
    let vault = MemoryVault()

    init() throws {
        sync = SyncService(
            container: try TopsetStore.makeContainer(inMemory: true),
            defaults: UserDefaults(suiteName: "sign-in-\(UUID().uuidString)") ?? .standard)
    }

    func signIn(_ transport: any HTTPTransport) throws -> SupabaseSignIn {
        let backend = try #require(Self.backend)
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

    static let profile = """
        {"id":"ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC","display_name":"Dana","tz":"America/Chicago",\
        "experience":"advanced","goal":"strength","goal_note":"Bench 275","schedule":{"days":["mon","thu"],\
        "session_minutes":75},"constraints":[{"area":"Left shoulder","note":"No overhead pressing","since":null}],\
        "exercise_notes":[],"bodyweight_lb":181,"birth_year":1990,"sex":null}
        """

    static let gyms = """
        {"gyms":[{"id":"gym_01JBX0A7Q4M2W7D1B5R6K3N0PZ","name":"Garage","is_default":true,"bar_lb":45,\
        "plates_lb":[45,25,10,5],"dumbbells":{"min_lb":5,"max_lb":50,"step_lb":5},"machine_step_lb":5,\
        "equipment":["barbell","squat_rack"]}]}
        """

    @Test("a returning lifter comes back with their profile and gyms, their goal and experience answered")
    func welcomeBack() async throws {
        let transport = Answer(body: Self.session, api: ["/v1/me": (200, Self.profile), "/v1/gyms": (200, Self.gyms)])
        let signIn = try signIn(transport)
        try await signIn.verify(code: "418207", email: "dana@example.com")
        let athlete = try #require(Profile(context: sync.container.mainContext).current())
        #expect(athlete.id == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
        #expect(athlete.basicsAnswered)
        #expect(athlete.displayName == "Dana")
        #expect(athlete.experience == .advanced)
        #expect(athlete.trainingDays == [.mon, .thu])
        #expect(athlete.limits.map(\.area) == ["Left shoulder"])
        #expect(athlete.email == "dana@example.com")
        #expect(athlete.gyms.map(\.name) == ["Garage"])
        #expect(athlete.defaultGym?.platesLb == [45, 25, 10, 5])
        #expect(athlete.preferences != nil)
        #expect(sync.configuration != nil)
    }

    @Test("signing in asks whether payment is on, so the page comes before Today")
    func switches() async throws {
        let transport = Answer(body: Self.session, api: ["/v1/features": (200, #"{"features":[],"oldest_build":0}"#)])
        try await signIn(transport).verify(code: "418207", email: "dana@example.com")
        #expect(transport.sent.withLock { $0 }.contains("/v1/features"))
    }

    @Test("with no account it asks what is on for everyone, naming nobody")
    func withoutAccount() async throws {
        let transport = Answer(body: #"{"features":[],"oldest_build":0}"#)
        let signIn = try signIn(transport)
        await signIn.readSwitches()
        #expect(transport.sent.withLock { $0 } == ["/features"])
        #expect(sync.configuration == nil)
    }

    @Test("a new lifter gets no profile on the phone, so setup runs")
    func newLifter() async throws {
        let signIn = try signIn(Answer(body: Self.session))
        try await signIn.verify(code: "418207", email: "dana@example.com")
        #expect(Profile(context: sync.container.mainContext).current() == nil)
        #expect(sync.configuration != nil)
    }

    @Test("an account that can't be read fails sign-in rather than run setup over it")
    func lookUpFails() async throws {
        let signIn = try signIn(Answer(body: Self.session, api: ["/v1/me": (503, "{}")]))
        await #expect(throws: SignInError.offline) {
            try await signIn.verify(code: "418207", email: "dana@example.com")
        }
        #expect(sync.configuration == nil)
        #expect(vault.load() == nil)
        #expect(Profile(context: sync.container.mainContext).current() == nil)
    }
}
