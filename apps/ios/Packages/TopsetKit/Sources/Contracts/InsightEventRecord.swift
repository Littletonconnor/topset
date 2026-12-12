import Foundation

/// What the lifter did to an insight, as POST /v1/insights/{id}/events takes
/// it: `InsightEventSpec` in packages/schema/src/insight.ts. The server turns
/// a dismissal or Show less into a block every AI must respect.
public struct InsightEventRecord: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case seen
        case opened
        case acted
        case pinned
        case unpinned
        case notNow = "not_now"
        case dismissed
        case showLess = "show_less"
        case answered
        case removedSeries = "removed_series"
    }

    /// The phone's own id, at most 40 characters, so a resend stores it once.
    public var id: String
    public var kind: Kind
    /// The answer tapped, for `answered`.
    public var answer: String?
    public var at: Date

    public init(id: String, kind: Kind, answer: String?, at: Date) {
        self.id = id
        self.kind = kind
        self.answer = answer
        self.at = at
    }

    enum CodingKeys: String, CodingKey {
        case id
        case kind
        case answer
        case at
    }

    /// Keys are never dropped: an event with no answer sends `"answer": null`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(answer, forKey: .answer)
        try container.encode(at, forKey: .at)
    }
}
