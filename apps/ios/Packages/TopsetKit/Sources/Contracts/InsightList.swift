import Foundation

/// GET /v1/insights: active and pinned insights from every AI, and the
/// blocks the lifter's dismissals put on future ones.
public struct InsightList: Codable, Sendable {
    public var insights: [InsightRecord]
    public var suppressions: [SuppressionRecord]
}

/// A block a dismissal put on future insights, listed in Home › Your AI on
/// Home where the lifter can lift it early: `Suppression` in insight.ts.
public struct SuppressionRecord: Codable, Hashable, Sendable, Identifiable {
    public var id: SuppressionID
    /// "topic", "template_topic_kind" or "series".
    public var rule: String
    public var topic: InsightRecord.Topic?
    public var template: String?
    public var topicKind: String?
    public var series: String?
    /// Nil: until the lifter adds the series back.
    public var until: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case rule
        case topic
        case template
        case topicKind = "topic_kind"
        case series
        case until
    }
}

extension InsightList {
    enum CodingKeys: String, CodingKey { case insights, suppressions }

    /// Leaves out insights newer than this build.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            insights: try values.known(InsightRecord.self, forKey: .insights),
            suppressions: try values.decode([SuppressionRecord].self, forKey: .suppressions))
    }
}
