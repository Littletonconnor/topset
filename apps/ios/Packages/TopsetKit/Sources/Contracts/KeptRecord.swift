import Foundation

/// One thing the app keeps for the lifter, as text only the app reads; no
/// value once the lifter took it away. `KeptItem` in packages/schema/src/kept.ts.
public struct KeptItemRecord: Codable, Hashable, Sendable {
    /// The longest value the server stores, in characters.
    public static let longest = 400_000

    public var key: String
    public var value: String?

    public init(key: String, value: String?) {
        self.key = key
        self.value = value
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(key, forKey: .key)
        // Said as null, never left out.
        try container.encode(value, forKey: .value)
    }
}

/// PUT /v1/kept: the values that changed on this phone.
public struct KeptItemsRecord: Codable, Sendable {
    /// The most values one request may carry.
    public static let limit = 500

    public var items: [KeptItemRecord]

    public init(items: [KeptItemRecord]) { self.items = items }
}

/// GET /v1/kept: what changed since the phone last read, deletions included.
public struct KeptRecord: Codable, Sendable {
    /// One file's version, made from its bytes; none once the lifter deleted it.
    public struct FileStamp: Codable, Hashable, Sendable {
        public var key: String
        public var version: String?

        public init(key: String, version: String?) {
            self.key = key
            self.version = version
        }
    }

    public var items: [KeptItemRecord]
    public var files: [FileStamp]
    /// Sent back as it came, to ask for only what changed since.
    public var asOf: String

    public init(items: [KeptItemRecord], files: [FileStamp], asOf: String) {
        self.items = items
        self.files = files
        self.asOf = asOf
    }

    enum CodingKeys: String, CodingKey {
        case items, files
        case asOf = "as_of"
    }
}

/// PUT and GET /v1/kept/file: one photo or route; no bytes deletes it.
public struct KeptFileRecord: Codable, Sendable {
    /// The largest file the server stores.
    public static let largest = 700_000

    public var key: String
    public var bytes: Data?

    public init(key: String, bytes: Data?) {
        self.key = key
        self.bytes = bytes
    }

    enum CodingKeys: String, CodingKey {
        case key
        case bytes = "bytes_base64"
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(key, forKey: .key)
        try container.encode(bytes, forKey: .bytes)
    }
}

/// GET /v1/metrics: every body metric the account has, for a phone just signed in on.
public struct MetricListRecord: Decodable, Sendable {
    /// One metric and where it came from. Nil for a kind this version doesn't know.
    public struct Stored: Decodable, Sendable {
        public var provider: String
        public var metric: MetricRecord?

        enum CodingKeys: String, CodingKey { case provider }

        public init(from decoder: any Decoder) throws {
            provider = try decoder.container(keyedBy: CodingKeys.self).decode(String.self, forKey: .provider)
            metric = try? MetricRecord(from: decoder)
        }
    }

    public var metrics: [Stored]
}
