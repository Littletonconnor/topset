#if DEBUG
    import APIClient
    import Foundation

    /// Points a debug build at a server on the same Mac, so a UI test can sign in
    /// and sync for real: `scripts/xcode.sh month` launches with
    /// `-TopsetServer http://127.0.0.1:8790`, which answers as the Topset API and
    /// as Supabase Auth. Release builds have no such argument.
    public enum TestServer {
        /// The launch argument's key, as `UserDefaults` reads it.
        public static let key = "TopsetServer"

        /// The server the launch names, or nil for production.
        public static var backend: Backend? {
            UserDefaults.standard.string(forKey: key).flatMap {
                Backend(api: $0, auth: $0 + "/auth/v1", publishableKey: "test")
            }
        }
    }

    /// Keeps a test server's session between launches: an unsigned simulator
    /// build can't write to the Keychain.
    public struct TestVault: SessionVault {
        private static let key = "testServer.session"

        public init() {}

        public func load() -> AuthSession? {
            UserDefaults.standard.data(forKey: Self.key).flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode(AuthSession.self, from: data) }
            }
        }

        public func save(_ session: AuthSession) {
            UserDefaults.standard.set(Diagnostics.attempt { try JSONEncoder().encode(session) }, forKey: Self.key)
        }

        public func clear() {
            UserDefaults.standard.removeObject(forKey: Self.key)
        }
    }
#endif
