import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("Supabase Auth API")
struct AuthAPITests {
    /// Answers every request with one status and body, and remembers what it was sent.
    final class Stub: HTTPTransport {
        let status: Int
        let body: Data
        let sent = Mutex<[URLRequest]>([])

        init(status: Int = 200, body: String = "{}") {
            self.status = status
            self.body = Data(body.utf8)
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            sent.withLock { $0.append(request) }
            let url = request.url ?? URL(filePath: "/")
            guard
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: nil, headerFields: [RequestReport.header: "1"])
            else { throw APIError.notHTTP }
            return (body, response)
        }

        var last: URLRequest? { sent.withLock { $0.last } }

        func lastBody() throws -> [String: Any] {
            let data = try #require(last?.httpBody)
            return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        }
    }

    struct Offline: HTTPTransport {
        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            throw URLError(.notConnectedToInternet)
        }
    }

    static let issuer = URL(string: "https://ref.supabase.test/auth/v1")
    static let tokenAnswer = """
        {"access_token":"at-1","token_type":"bearer","expires_in":3600,"expires_at":1796003600,
        "refresh_token":"rt-1","user":{"id":"8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c","email":"dana@example.com"}}
        """

    func api(_ transport: any HTTPTransport) throws -> AuthAPI {
        AuthAPI(issuer: try #require(Self.issuer), publishableKey: "sb_publishable_test", transport: transport)
    }

    @Test("sending a code posts the email with the publishable key")
    func sendCode() async throws {
        let stub = Stub()
        try await api(stub).sendCode(to: "dana@example.com")
        let request = try #require(stub.last)
        #expect(request.url?.absoluteString == "https://ref.supabase.test/auth/v1/otp")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "apikey") == "sb_publishable_test")
        let body = try stub.lastBody()
        #expect(body["email"] as? String == "dana@example.com")
        #expect(body["create_user"] as? Bool == true)
        #expect(body["gotrue_meta_security"] == nil)
    }

    @Test("the check's answer goes where Supabase looks for it")
    func sendCodeWithProof() async throws {
        let stub = Stub()
        try await api(stub).sendCode(to: "dana@example.com", proof: "token")
        let security = try #require(stub.lastBody()["gotrue_meta_security"] as? [String: String])
        #expect(security == ["captcha_token": "token"])
    }

    @Test("verifying a code returns the session")
    func verify() async throws {
        let stub = Stub(body: Self.tokenAnswer)
        let session = try await api(stub).verify(code: "418207", email: "dana@example.com")
        #expect(session.accessToken == "at-1")
        #expect(session.refreshToken == "rt-1")
        #expect(session.userID == "8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c")
        #expect(session.expiresAt == Date(timeIntervalSince1970: 1_796_003_600))
        let body = try stub.lastBody()
        #expect(body["type"] as? String == "email")
        #expect(body["token"] as? String == "418207")
        #expect(stub.last?.url?.absoluteString == "https://ref.supabase.test/auth/v1/verify")
    }

    @Test("Sign in with Apple sends the identity token and raw nonce")
    func apple() async throws {
        let stub = Stub(body: Self.tokenAnswer)
        _ = try await api(stub).signInWithApple(identityToken: "apple-jwt", nonce: "raw-nonce")
        #expect(stub.last?.url?.absoluteString == "https://ref.supabase.test/auth/v1/token?grant_type=id_token")
        let body = try stub.lastBody()
        #expect(body["provider"] as? String == "apple")
        #expect(body["id_token"] as? String == "apple-jwt")
        #expect(body["nonce"] as? String == "raw-nonce")
    }

    @Test("refreshing sends the refresh token")
    func refresh() async throws {
        let stub = Stub(body: Self.tokenAnswer)
        _ = try await api(stub).refresh("rt-0")
        #expect(stub.last?.url?.absoluteString == "https://ref.supabase.test/auth/v1/token?grant_type=refresh_token")
        #expect(try stub.lastBody()["refresh_token"] as? String == "rt-0")
    }

    @Test("signing out ends this phone's session with its access token")
    func signOut() async throws {
        let stub = Stub(status: 204, body: "")
        let live = AuthSession(
            accessToken: "at-1", refreshToken: "rt-1", expiresAt: .now.addingTimeInterval(3000), userID: "u", email: nil
        )
        try await api(stub).signOut(live)
        #expect(stub.sent.withLock { $0.count } == 1)
        let request = try #require(stub.last)
        #expect(request.url?.absoluteString == "https://ref.supabase.test/auth/v1/logout?scope=local")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer at-1")
        #expect(request.value(forHTTPHeaderField: "apikey") == "sb_publishable_test")
    }

    @Test("an expired session is refreshed first, so logging out still ends it")
    func signOutExpired() async throws {
        let stub = Stub(body: Self.tokenAnswer)
        let expired = AuthSession(
            accessToken: "at-0", refreshToken: "rt-0", expiresAt: .now.addingTimeInterval(-60), userID: "u", email: nil)
        try await api(stub).signOut(expired)
        let urls = stub.sent.withLock { $0.map { $0.url?.absoluteString } }
        #expect(
            urls == [
                "https://ref.supabase.test/auth/v1/token?grant_type=refresh_token",
                "https://ref.supabase.test/auth/v1/logout?scope=local",
            ])
        #expect(stub.last?.value(forHTTPHeaderField: "Authorization") == "Bearer at-1")
    }

    @Test(
        "Supabase's refusals become one reason each",
        arguments: [
            (403, #"{"error_code":"otp_expired"}"#, AuthError.wrongCode),
            (400, #"{"error_code":"captcha_failed"}"#, .needsCheck),
            (429, #"{"error_code":"over_email_send_rate_limit"}"#, .tooSoon),
            (400, #"{"error_code":"refresh_token_already_used"}"#, .signedOut),
            (503, "", .offline),
            (400, #"{"error_code":"validation_failed"}"#, .failed),
        ]
    )
    func refusals(status: Int, body: String, expected: AuthError) async throws {
        let api = try api(Stub(status: status, body: body))
        await #expect(throws: expected) { try await api.verify(code: "418207", email: "dana@example.com") }
    }

    @Test("no network is offline")
    func offline() async throws {
        let api = try api(Offline())
        await #expect(throws: AuthError.offline) { try await api.sendCode(to: "dana@example.com") }
    }

    @Test("an answer that isn't a session fails")
    func badAnswer() async throws {
        let api = try api(Stub(body: #"{"user":null}"#))
        await #expect(throws: AuthError.failed) { try await api.verify(code: "418207", email: "dana@example.com") }
    }
}
