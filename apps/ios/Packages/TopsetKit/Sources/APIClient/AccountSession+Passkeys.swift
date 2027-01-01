import Contracts

/// The signed-in account's passkeys, each call with a token that still works.
extension AccountSession {
    public func passkeys() async throws(AuthError) -> [Passkey] {
        try await api.passkeys(token: accessToken())
    }

    public func newPasskeyChallenge() async throws(AuthError) -> PasskeyChallenge {
        try await api.newPasskeyChallenge(token: accessToken())
    }

    public func add(_ passkey: NewPasskey, for challenge: PasskeyChallenge) async throws(AuthError) -> Passkey {
        try await api.add(passkey, for: challenge, token: accessToken())
    }

    public func removePasskey(id: String) async throws(AuthError) {
        try await api.removePasskey(id: id, token: accessToken())
    }
}
