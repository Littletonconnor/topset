import Foundation

// A workout or PR sent as a link: packages/schema/src/sharedLinks.ts.

/// PUT /v1/links/{code}/workout's body: the page's words as the lifter saw them, weights left out if they hide them.
public struct WorkoutLinkSpecRecord: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case workout, best
    }

    /// One lift and its top set.
    public struct Line: Codable, Hashable, Sendable {
        public var name: String
        public var figure: String
        public var best: Bool

        public init(name: String, figure: String, best: Bool) {
            self.name = name
            self.figure = figure
            self.best = best
        }
    }

    public var sessionID: SessionID
    public var kind: Kind
    /// The workout, or for a PR its lift.
    public var name: String
    /// "14 sets, 2 PRs" or "255 lb × 6"; nil for a PR with its weight hidden.
    public var detail: String?
    public var lines: [Line]
    public var jpeg: Data

    enum CodingKeys: String, CodingKey {
        case kind, name, detail, lines
        case sessionID = "session_id"
        case jpeg = "jpeg_base64"
    }

    public init(sessionID: SessionID, kind: Kind, name: String, detail: String?, lines: [Line], jpeg: Data) {
        self.sessionID = sessionID
        self.kind = kind
        self.name = name
        self.detail = detail
        self.lines = lines
        self.jpeg = jpeg
    }

    /// Every key goes up, a missing detail as null.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sessionID, forKey: .sessionID)
        try container.encode(kind, forKey: .kind)
        try container.encode(name, forKey: .name)
        try container.encode(detail, forKey: .detail)
        try container.encode(lines, forKey: .lines)
        try container.encode(jpeg, forKey: .jpeg)
    }
}
