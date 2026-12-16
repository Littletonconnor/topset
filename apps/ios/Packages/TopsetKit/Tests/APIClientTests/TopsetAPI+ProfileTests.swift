import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The profile, settings, gyms, AI connections and feedback.
extension TopsetAPITests {
    static func profile() -> AthleteProfileRecord {
        AthleteProfileRecord(
            displayName: "Connor", tz: "America/Chicago", experience: "intermediate", goal: "muscle", goalNote: nil,
            schedule: .init(days: ["mon", "thu"], sessionMinutes: 60), constraints: [], bodyweightLb: nil,
            birthYear: nil, sex: nil)
    }

    @Test("PUT /v1/me writes every key, nulls included")
    func putProfile() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.putProfile(Self.profile())
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/me")
        let body = try #require(request.httpBody.map { String(decoding: $0, as: UTF8.self) })
        #expect(body.contains(#""goal_note":null"#))
        #expect(body.contains(#""schedule":{"days":["mon","thu"],"session_minutes":60}"#))
    }

    @Test("POST /v1/me/apple-revoke sends Apple's code")
    func revokeApple() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.revokeAppleSignIn(authorizationCode: "c0de")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/v1/me/apple-revoke")
        let body = try #require(request.httpBody.map { String(decoding: $0, as: UTF8.self) })
        #expect(body == #"{"authorization_code":"c0de"}"#)
    }

    @Test("no profile on the server is a new lifter; one that doesn't read is an error, not a new lifter")
    func readProfile() async throws {
        let base = try #require(Self.base)
        let missing = TopsetAPI(
            baseURL: base, token: "x", transport: StubTransport(status: 404, body: #"{"error":"not_found"}"#))
        #expect(try await missing.profile() == nil)
        let body = String(decoding: try WireFormat.encoder().encode(Self.profile()), as: UTF8.self)
        let found = TopsetAPI(baseURL: base, token: "x", transport: StubTransport(status: 200, body: body))
        #expect(try await found.profile()?.displayName == "Connor")
        let odd = TopsetAPI(baseURL: base, token: "x", transport: StubTransport(status: 200, body: #"{"id":1}"#))
        await #expect(throws: (any Error).self) { try await odd.profile() }
    }

    @Test("asks for a window of workouts by local dates")
    func sessionWindow() async throws {
        let transport = StubTransport(status: 200, body: #"{"sessions":[],"earlier":"2026-08-30"}"#)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let page = try await api.sessions(from: "2026-09-18", to: "2026-12-17")
        #expect(page.earlier == "2026-08-30")
        let url = try #require(transport.sent.withLock { $0.first?.url })
        #expect(url.path() == "/v1/sessions")
        #expect(url.query() == "from=2026-09-18&to=2026-12-17")
    }

    @Test("no settings on the server yet reads as nil, not an error")
    func settingsMissing() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 404))
        #expect(try await api.settings() == nil)
    }

    @Test("a gym goes to its own path; deleting one the server lacks still counts")
    func gyms() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let gym = GymRecord(
            id: GymID(), name: "Garage", isDefault: true, barLb: 45, platesLb: [45, 25],
            dumbbells: .init(
                minLb: 5, maxLb: 50, stepLb: 5), machineStepLb: 5, equipment: ["barbell"])
        try await api.putGym(gym)
        #expect(transport.sent.withLock { $0.first?.url?.path() } == "/v1/gyms/\(gym.id.rawValue)")
        let gone = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 404))
        try await gone.deleteGym(gym.id)
    }

    @Test("feedback goes to its own path, PUT, with its keys")
    func feedback() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let message = FeedbackRecord(
            id: FeedbackID(), body: "Plate math is great.", appVersion: "1.0 (42)", device: "iPhone17,1 · iOS 26.2",
            screen: "settings", sentAt: Date(timeIntervalSince1970: 1_797_271_200))
        try await api.putFeedback(message)
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/feedback/\(message.id.rawValue)")
        let body = try #require(request.httpBody.map { String(decoding: $0, as: UTF8.self) })
        #expect(body.contains(#""body":"Plate math is great.""#))
    }

    @Test("reads connections with their switches, and sets them back")
    func connections() async throws {
        let id = ConnectionID()
        let body = """
            {"connections":[{"id":"\(id.rawValue)","athlete_id":"ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ",\
            "created_at":"2026-12-11T15:00:00.000Z","created_by":{"kind":"user","connection_id":null,"name":"You"},\
            "updated_at":"2026-12-11T15:00:00.000Z","updated_by":{"kind":"user","connection_id":null,"name":"You"},\
            "rev":0,"deleted_at":null,"client":"claude","display_name":"Claude","oauth_client_id":"abc",\
            "scopes":["training:read","health:read"],"auto_accept":"session_adjustments","save_reports":true,\
            "shares_health":false,"posts_to_home":false,"last_used_at":null,"revoked_at":null}]}
            """
        let api = TopsetAPI(
            baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 200, body: body))
        let connection = try #require(try await api.connections().first)
        #expect(connection.id == id)
        #expect(connection.preferences.autoAcceptSessionTweaks)
        #expect(!connection.preferences.sharesHealth)
        #expect(!connection.preferences.postsToHome)

        let transport = StubTransport(status: 200, body: "{}")
        let sender = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await sender.putConnectionPreferences(id, connection.preferences)
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.url?.path() == "/v1/connections/\(id.rawValue)/preferences")
        let sent =
            #"{"auto_accept":"session_adjustments","posts_to_home":false,"save_reports":true,"shares_health":false}"#
        #expect(request.httpBody.map { String(decoding: $0, as: UTF8.self) } == sent)
    }

    @Test("disconnecting one the server no longer has still counts")
    func disconnect() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 404))
        try await api.deleteConnection(ConnectionID())
    }
}
