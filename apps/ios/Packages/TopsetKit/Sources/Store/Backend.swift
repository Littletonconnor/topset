import Foundation

/// The servers the app talks to: the Topset API and Supabase Auth. The
/// publishable key is public by design; it only names the project.
public struct Backend: Sendable {
    /// The Topset API's origin.
    public let api: URL
    /// Supabase Auth, ending in /auth/v1.
    public let auth: URL
    public let publishableKey: String

    public init?(api: String, auth: String, publishableKey: String) {
        guard let api = URL(string: api), let auth = URL(string: auth) else { return nil }
        self.api = api
        self.auth = auth
        self.publishableKey = publishableKey
    }

    /// The privacy policy, served by the API.
    public var privacy: URL { api.appending(path: "privacy") }

    /// The terms of use, served by the API.
    public var terms: URL { api.appending(path: "terms") }

    /// Help and contact, served by the API: the App Store's support link.
    public var support: URL { api.appending(path: "support") }

    /// The page that checks a person is asking for a code, served by the API.
    public var signInCheck: URL { api.appending(path: "sign-in/check") }

    /// Topset in production: mcp.gettopset.app and its Supabase project.
    public static let production = Backend(
        api: "https://mcp.gettopset.app",
        auth: "https://wizgcgxtvqrfspurqakd.supabase.co/auth/v1",
        publishableKey: "sb_publishable_EKtjiIgKnZiAfYMeAdnH0w_ChyWSdm_"
    )
}
