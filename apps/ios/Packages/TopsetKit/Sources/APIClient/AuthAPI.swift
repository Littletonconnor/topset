import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Supabase Auth's REST endpoints the phone uses: an emailed code, Sign
/// in with Apple, refreshing a session and signing out. Every call gives up within 15
/// seconds, because a sign-in screen waits on it.
public struct AuthAPI: Sendable {
    /// Supabase Auth's address, such as https://<ref>.supabase.co/auth/v1.
    public let issuer: URL
    private let publishableKey: String
    private let transport: any HTTPTransport
    private let now: @Sendable () -> Date

    /// - Parameters:
    ///   - issuer: Supabase Auth's address, ending in /auth/v1.
    ///   - publishableKey: the project's public key, "sb_publishable_…".
    public init(
        issuer: URL,
        publishableKey: String,
        transport: any HTTPTransport = URLSessionTransport(waitsForConnectivity: false, timeout: 15),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.issuer = issuer
        self.publishableKey = publishableKey
        self.transport = transport
        self.now = now
    }

    /// Emails a code, making the account on first use. `proof` is the answer of the check that a person is
    /// asking, sent after Supabase refuses with `.needsCheck`.
    public func sendCode(to email: String, proof: String? = nil) async throws(AuthError) {
        var body: JSONBody = ["email": email, "create_user": true]
        if let proof { body["gotrue_meta_security"] = ["captcha_token": proof] }
        _ = try await post("otp", body: body)
    }

    /// Exchanges the emailed code for a session.
    public func verify(code: String, email: String) async throws(AuthError) -> AuthSession {
        try await session(from: post("verify", body: ["type": "email", "email": email, "token": code] as JSONBody))
    }

    /// Exchanges Sign in with Apple's identity token for a session. `nonce`
    /// is the raw nonce whose SHA-256 the Apple request carried.
    public func signInWithApple(identityToken: String, nonce: String?) async throws(AuthError) -> AuthSession {
        var body: JSONBody = ["provider": "apple", "id_token": identityToken]
        if let nonce { body["nonce"] = nonce }
        return try await session(from: post("token", query: ("grant_type", "id_token"), body: body))
    }

    /// Swaps a refresh token for a new session. Each refresh token works once.
    public func refresh(_ refreshToken: String) async throws(AuthError) -> AuthSession {
        try await session(
            from: post(
                "token", query: ("grant_type", "refresh_token"), body: ["refresh_token": refreshToken] as JSONBody))
    }

    /// Ends this phone's session on Supabase, so its refresh token stops
    /// working. Other phones and AI connections stay signed in. Logging out
    /// needs a live access token, so one about to run out is refreshed first.
    public func signOut(_ session: AuthSession) async throws(AuthError) {
        var token = session.accessToken
        if session.expires(within: 60, of: now()) { token = try await refresh(session.refreshToken).accessToken }
        _ = try await post("logout", query: ("scope", "local"), bearer: token, body: [:] as JSONBody)
    }

    func session(from data: Data) throws(AuthError) -> AuthSession {
        do {
            return try JSONDecoder().decode(TokenAnswer.self, from: data).session(receivedAt: now())
        } catch {
            throw .failed
        }
    }

    func post(
        _ path: String, query: (name: String, value: String)? = nil, bearer: String? = nil, body: JSONBody
    ) async throws(AuthError) -> Data {
        var request = request("POST", path, query: query, bearer: bearer)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        } catch {
            throw .failed
        }
        return try await send(request)
    }

    func request(
        _ method: String, _ path: String, query: (name: String, value: String)? = nil, bearer: String?
    ) -> URLRequest {
        var url = issuer.appending(path: path)
        if let query { url = url.appending(queryItems: [URLQueryItem(name: query.name, value: query.value)]) }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = method
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        if let bearer { request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization") }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    func send(_ request: URLRequest) async throws(AuthError) -> Data {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch {
            throw .offline
        }
        guard (200..<300).contains(response.statusCode) else {
            let code = (try? JSONDecoder().decode(AuthErrorBody.self, from: data))?.errorCode
            throw AuthError(status: response.statusCode, code: code)
        }
        return data
    }
}

typealias JSONBody = [String: any Sendable]

/// Supabase Auth's error shape: `{ "code": 403, "error_code": "otp_expired", "msg": "…" }`.
private struct AuthErrorBody: Decodable {
    let errorCode: String?

    enum CodingKeys: String, CodingKey {
        case errorCode = "error_code"
    }
}
