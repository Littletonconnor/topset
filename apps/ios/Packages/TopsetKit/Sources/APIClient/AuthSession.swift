import Foundation

/// A signed-in Topset account, as Supabase Auth answers a sign-in or a
/// refresh. The access token lasts about an hour; the refresh token swaps it
/// for a new pair, once.
public struct AuthSession: Codable, Equatable, Sendable {
    public var accessToken: String
    public var refreshToken: String
    public var expiresAt: Date
    /// The account's UUID. The lifter's athlete id is derived from it.
    public var userID: String
    public var email: String?

    public init(accessToken: String, refreshToken: String, expiresAt: Date, userID: String, email: String?) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
        self.userID = userID
        self.email = email
    }

    /// True when the access token runs out within `margin` of `now`.
    public func expires(within margin: TimeInterval, of now: Date) -> Bool {
        expiresAt.timeIntervalSince(now) < margin
    }
}

/// Supabase's token answer: `{ access_token, refresh_token, expires_at, user }`.
struct TokenAnswer: Decodable {
    struct User: Decodable {
        let id: String
        let email: String?
    }

    let accessToken: String
    let refreshToken: String
    let expiresIn: Double?
    let expiresAt: Double?
    let user: User

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case expiresAt = "expires_at"
        case user
    }

    func session(receivedAt now: Date) -> AuthSession {
        let expiry =
            expiresAt.map { Date(timeIntervalSince1970: $0) } ?? now.addingTimeInterval(expiresIn ?? 3600)
        return AuthSession(
            accessToken: accessToken, refreshToken: refreshToken, expiresAt: expiry, userID: user.id, email: user.email
        )
    }
}
