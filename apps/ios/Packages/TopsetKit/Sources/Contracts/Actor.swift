/// Who did something: you, an AI connection, the system or an import.
/// Mirrors `Actor` in packages/schema/src/attribution.ts.
public struct Actor: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case user
        case ai
        case system
        case `import`
    }

    public var kind: Kind
    /// Set exactly when `kind` is `.ai`.
    public var connectionId: String?
    /// "You", "Claude", "Strong import".
    public var name: String

    public init(kind: Kind, connectionId: String? = nil, name: String) {
        self.kind = kind
        self.connectionId = connectionId
        self.name = name
    }

    /// The lifter, logging on the phone.
    public static let you = Actor(kind: .user, name: "You")

    enum CodingKeys: String, CodingKey {
        case kind
        case connectionId = "connection_id"
        case name
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(Kind.self, forKey: .kind)
        connectionId = try container.decodeIfPresent(String.self, forKey: .connectionId)
        name = try container.decode(String.self, forKey: .name)
    }

    // The schema's nullable fields must be present as null, not left out.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encode(connectionId, forKey: .connectionId)
        try container.encode(name, forKey: .name)
    }
}

/// An inclusive range on the wire: `{ "min": 6, "max": 8 }`.
public struct WireRange: Codable, Hashable, Sendable {
    public var min: Double
    public var max: Double

    public init(min: Double, max: Double) {
        self.min = min
        self.max = max
    }
}
