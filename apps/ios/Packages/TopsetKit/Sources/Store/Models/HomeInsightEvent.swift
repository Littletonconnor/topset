import Contracts
import Foundation
import SwiftData

/// One tap on an insight waiting to reach the server, kept until it has.
@Model
public final class HomeInsightEvent {
    /// The event's own id, at most 40 characters, so a resend stores it once.
    @Attribute(.unique) public var id: String
    public var insightID: String
    var kindRaw: String
    public var answer: String?
    public var at: Date

    init(insightID: String, kind: InsightEventRecord.Kind, answer: String?, at date: Date) {
        id = "evt_\(ULID.make())"
        self.insightID = insightID
        kindRaw = kind.rawValue
        self.answer = answer
        at = date
    }

    var record: InsightEventRecord? {
        guard let kind = InsightEventRecord.Kind(rawValue: kindRaw) else { return nil }
        return InsightEventRecord(id: id, kind: kind, answer: answer, at: at)
    }
}
