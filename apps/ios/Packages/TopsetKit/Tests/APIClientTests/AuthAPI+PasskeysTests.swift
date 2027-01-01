import Contracts
import Foundation
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("Supabase passkeys API")
struct AuthAPIPasskeysTests {
    typealias Stub = AuthAPITests.Stub

    static let signing = PasskeyChallenge(id: "ch-1", challenge: Data([251, 255]), domain: "gettopset.app")

    private func api(_ stub: Stub) throws -> AuthAPI { try AuthAPITests().api(stub) }

    @Test("signing in asks for a challenge, with the check's answer when there is one")
    func challenge() async throws {
        let stub = Stub(
            body: #"{"challenge_id":"ch-1","options":{"challenge":"-_8","rpId":"gettopset.app"},"expires_at":1}"#)
        #expect(try await api(stub).passkeyChallenge() == Self.signing)
        #expect(stub.last?.url?.path() == "/auth/v1/passkeys/authentication/options")
        #expect(try stub.lastBody().isEmpty)
        _ = try await api(stub).passkeyChallenge(proof: "token")
        #expect(try stub.lastBody()["gotrue_meta_security"] as? [String: String] == ["captcha_token": "token"])
    }

    @Test("a signed challenge is sent as WebAuthn writes it and opens a session")
    func signIn() async throws {
        let stub = Stub(body: AuthAPITests.tokenAnswer)
        let signed = SignedPasskey(
            credentialID: Data([251, 255]), clientData: Data([1]), authenticatorData: Data([2]), signature: Data([3]),
            userID: Data([4]))
        #expect(try await api(stub).signIn(signed, for: Self.signing).refreshToken == "rt-1")
        #expect(stub.last?.url?.path() == "/auth/v1/passkeys/authentication/verify")
        let body = try stub.lastBody()
        #expect(body["challenge_id"] as? String == "ch-1")
        let credential = try #require(body["credential"] as? [String: Any])
        #expect(credential["id"] as? String == "-_8")
        #expect(credential["rawId"] as? String == "-_8")
        #expect(credential["type"] as? String == "public-key")
        #expect(
            credential["response"] as? [String: String] == [
                "clientDataJSON": "AQ", "authenticatorData": "Ag", "signature": "Aw", "userHandle": "BA",
            ])
    }

    @Test("a passkey no account has any more says so")
    func unknown() async throws {
        let stub = Stub(status: 400, body: #"{"error_code":"webauthn_credential_not_found"}"#)
        let signed = SignedPasskey(
            credentialID: Data(), clientData: Data(), authenticatorData: Data(), signature: Data(), userID: Data())
        await #expect(throws: AuthError.unknownPasskey) {
            try await api(stub).signIn(signed, for: Self.signing)
        }
    }

    @Test("adding one is for the signed-in account")
    func add() async throws {
        let options = Stub(
            body: """
                {"challenge_id":"ch-2","options":{"challenge":"-_8","rp":{"id":"gettopset.app","name":"Topset"},
                "user":{"id":"AQI","name":"dana@example.com","displayName":"Dana"}}}
                """)
        let challenge = try await api(options).newPasskeyChallenge(token: "at-1")
        #expect(challenge.owner == .init(id: Data([1, 2]), name: "dana@example.com"))
        #expect(options.last?.value(forHTTPHeaderField: "Authorization") == "Bearer at-1")

        let kept = Stub(body: #"{"id":"pk-1","friendly_name":"iCloud Keychain","created_at":"2027-01-01T00:00:00Z"}"#)
        let made = NewPasskey(credentialID: Data([9]), clientData: Data([1]), attestation: Data([2]))
        let passkey = try await api(kept).add(made, for: challenge, token: "at-1")
        #expect(passkey == Passkey(id: "pk-1", name: "iCloud Keychain"))
        let credential = try #require(try kept.lastBody()["credential"] as? [String: Any])
        #expect(
            credential["response"] as? [String: String] == ["clientDataJSON": "AQ", "attestationObject": "Ag"])
    }

    @Test("the account's passkeys are read and removed with its token")
    func manage() async throws {
        let list = Stub(body: #"[{"id":"pk-1"}]"#)
        #expect(try await api(list).passkeys(token: "at-1") == [Passkey(id: "pk-1", name: nil)])
        #expect(list.last?.httpMethod == "GET")
        #expect(list.last?.httpBody == nil)
        try await api(list).removePasskey(id: "pk-1", token: "at-1")
        #expect(list.last?.httpMethod == "DELETE")
        #expect(list.last?.url?.path() == "/auth/v1/passkeys/pk-1")
        #expect(list.last?.value(forHTTPHeaderField: "Authorization") == "Bearer at-1")
    }
}
