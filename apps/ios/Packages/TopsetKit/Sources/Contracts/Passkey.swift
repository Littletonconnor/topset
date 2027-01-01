import Foundation

/// A passkey on the account: who keeps it, and which one it is.
public struct Passkey: Decodable, Equatable, Identifiable, Sendable {
    public let id: String
    /// "iCloud Keychain", "1Password": Supabase names it after the app that made it.
    public let name: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name = "friendly_name"
    }

    public init(id: String, name: String?) {
        self.id = id
        self.name = name
    }
}

/// What a passkey is asked to sign. Good for one try, within five minutes.
public struct PasskeyChallenge: Equatable, Sendable {
    public let id: String
    public let challenge: Data
    /// The domain the passkey belongs to, such as gettopset.app.
    public let domain: String
    /// The account a new passkey is for; nil when signing in, where the passkey says.
    public let owner: Owner?

    public struct Owner: Equatable, Sendable {
        public let id: Data
        /// What the phone's list of passkeys shows: the account's email.
        public let name: String

        public init(id: Data, name: String) {
            self.id = id
            self.name = name
        }
    }

    public init(id: String, challenge: Data, domain: String, owner: Owner? = nil) {
        self.id = id
        self.challenge = challenge
        self.domain = domain
        self.owner = owner
    }
}

/// A new passkey, as the phone made it.
public struct NewPasskey: Equatable, Sendable {
    public let credentialID: Data
    public let clientData: Data
    public let attestation: Data

    public init(credentialID: Data, clientData: Data, attestation: Data) {
        self.credentialID = credentialID
        self.clientData = clientData
        self.attestation = attestation
    }
}

/// A challenge signed by a passkey the person chose.
public struct SignedPasskey: Equatable, Sendable {
    public let credentialID: Data
    public let clientData: Data
    public let authenticatorData: Data
    public let signature: Data
    public let userID: Data

    public init(credentialID: Data, clientData: Data, authenticatorData: Data, signature: Data, userID: Data) {
        self.credentialID = credentialID
        self.clientData = clientData
        self.authenticatorData = authenticatorData
        self.signature = signature
        self.userID = userID
    }
}
