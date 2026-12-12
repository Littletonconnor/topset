import Contracts
import Foundation
import SwiftData

/// A block a dismissal put on future insights, listed in Your AI on Home so
/// the lifter can lift it early. The server makes them; the phone shows them.
@Model
public final class InsightBlock {
    /// "sup_…".
    @Attribute(.unique) public var id: String
    /// "topic", "template_topic_kind" or "series".
    public var rule: String
    /// "deadlift", "back", "weekly_check_in": what is blocked.
    public var subject: String
    /// "exercise", "muscle_group"; nil for a series.
    public var subjectKind: String?
    public var template: String?
    /// Nil: until the lifter adds the series back.
    public var until: Date?

    init(_ record: SuppressionRecord) {
        id = record.id.rawValue
        rule = record.rule
        subject = record.topic?.id ?? record.series ?? record.topicKind ?? ""
        subjectKind = record.topic?.kind ?? record.topicKind
        template = record.template
        until = record.until
    }
}
