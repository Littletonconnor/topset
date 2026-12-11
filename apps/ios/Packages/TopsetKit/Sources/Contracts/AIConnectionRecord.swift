import Foundation

/// An AI the lifter connected, as GET /v1/connections sends it: `AiConnection`
/// in packages/schema/src/audit.ts. The server makes it when the lifter
/// approves the AI's sign-in; the phone only reads it and sets its switches.
public struct AIConnectionRecord: Decodable, Hashable, Sendable, Identifiable {
    public var id: ConnectionID
    /// "claude", "chatgpt", "gemini", "cursor" or "other".
    public var client: String
    public var displayName: String
    public var scopes: [String]
    public var preferences: ConnectionPreferencesRecord
    public var createdAt: Date
    public var lastUsedAt: Date?
    public var revokedAt: Date?

    public init(
        id: ConnectionID, client: String, displayName: String, scopes: [String],
        preferences: ConnectionPreferencesRecord, createdAt: Date, lastUsedAt: Date? = nil, revokedAt: Date? = nil
    ) {
        self.id = id
        self.client = client
        self.displayName = displayName
        self.scopes = scopes
        self.preferences = preferences
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.revokedAt = revokedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, client, scopes
        case displayName = "display_name"
        case createdAt = "created_at"
        case lastUsedAt = "last_used_at"
        case revokedAt = "revoked_at"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(ConnectionID.self, forKey: .id)
        client = try container.decode(String.self, forKey: .client)
        displayName = try container.decode(String.self, forKey: .displayName)
        scopes = try container.decode([String].self, forKey: .scopes)
        preferences = try ConnectionPreferencesRecord(from: decoder)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        lastUsedAt = try container.decodeIfPresent(Date.self, forKey: .lastUsedAt)
        revokedAt = try container.decodeIfPresent(Date.self, forKey: .revokedAt)
    }
}

/// GET /v1/connections.
public struct AIConnectionList: Decodable, Sendable {
    public var connections: [AIConnectionRecord]
}
