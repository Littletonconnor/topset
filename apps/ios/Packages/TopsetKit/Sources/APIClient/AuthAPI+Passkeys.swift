import Contracts
import Foundation

/// Supabase Auth's passkey endpoints. Each way in is two calls: ask for a challenge, then hand back what the
/// passkey signed. Bytes travel as base64url, as the WebAuthn standard writes them.
extension AuthAPI {
    /// What a passkey signs to sign in. `proof` is the answer of the check that a person is asking.
    public func passkeyChallenge(proof: String? = nil) async throws(AuthError) -> PasskeyChallenge {
        var body: JSONBody = [:]
        if let proof { body["gotrue_meta_security"] = ["captcha_token": proof] }
        return try challenge(from: await post("passkeys/authentication/options", body: body))
    }

    /// Exchanges a signed challenge for a session.
    public func signIn(_ passkey: SignedPasskey, for challenge: PasskeyChallenge) async throws(AuthError) -> AuthSession
    {
        let response = [
            "clientDataJSON": passkey.clientData.base64URL, "authenticatorData": passkey.authenticatorData.base64URL,
            "signature": passkey.signature.base64URL, "userHandle": passkey.userID.base64URL,
        ]
        return try session(
            from: await post(
                "passkeys/authentication/verify",
                body: answer(to: challenge, credentialID: passkey.credentialID, response: response)))
    }

    /// What a new passkey for the signed-in account signs.
    func newPasskeyChallenge(token: String) async throws(AuthError) -> PasskeyChallenge {
        try challenge(from: await post("passkeys/registration/options", bearer: token, body: [:]))
    }

    /// Keeps a new passkey on the signed-in account.
    func add(_ passkey: NewPasskey, for challenge: PasskeyChallenge, token: String) async throws(AuthError) -> Passkey {
        let response = [
            "clientDataJSON": passkey.clientData.base64URL, "attestationObject": passkey.attestation.base64URL,
        ]
        return try decode(
            Passkey.self,
            from: await post(
                "passkeys/registration/verify", bearer: token,
                body: answer(to: challenge, credentialID: passkey.credentialID, response: response)))
    }

    /// The signed-in account's passkeys.
    func passkeys(token: String) async throws(AuthError) -> [Passkey] {
        try decode([Passkey].self, from: await send(request("GET", "passkeys", bearer: token)))
    }

    /// Takes a passkey off the signed-in account, so it no longer signs in.
    func removePasskey(id: String, token: String) async throws(AuthError) {
        _ = try await send(request("DELETE", "passkeys/\(id)", bearer: token))
    }

    private func answer(to challenge: PasskeyChallenge, credentialID: Data, response: [String: String]) -> JSONBody {
        let id = credentialID.base64URL
        let none: [String: String] = [:]
        let credential: JSONBody = [
            "id": id, "rawId": id, "type": "public-key", "response": response, "clientExtensionResults": none,
            "authenticatorAttachment": "platform",
        ]
        return ["challenge_id": challenge.id, "credential": credential]
    }

    private func challenge(from data: Data) throws(AuthError) -> PasskeyChallenge {
        let answer = try decode(ChallengeAnswer.self, from: data)
        guard let challenge = Data(base64URL: answer.options.challenge),
            let domain = answer.options.rpId ?? answer.options.rp?.id
        else { throw .failed }
        let owner = answer.options.user.flatMap { user in
            Data(base64URL: user.id).map { PasskeyChallenge.Owner(id: $0, name: user.name) }
        }
        return PasskeyChallenge(id: answer.id, challenge: challenge, domain: domain, owner: owner)
    }

    private func decode<Answer: Decodable>(_ type: Answer.Type, from data: Data) throws(AuthError) -> Answer {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw .failed
        }
    }
}

/// `{ challenge_id, options }`, where `options` is WebAuthn's own shape.
private struct ChallengeAnswer: Decodable {
    struct Options: Decodable {
        struct Party: Decodable { let id: String }
        struct Owner: Decodable {
            let id: String
            let name: String
        }

        let challenge: String
        /// Signing in names the domain here, a new passkey in `rp`.
        let rpId: String?
        let rp: Party?
        let user: Owner?
    }

    let id: String
    let options: Options

    enum CodingKeys: String, CodingKey {
        case id = "challenge_id"
        case options
    }
}

extension Data {
    var base64URL: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(base64URL text: String) {
        let plain = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        self.init(base64Encoded: plain + String(repeating: "=", count: (4 - plain.count % 4) % 4))
    }
}
