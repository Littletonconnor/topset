import Foundation

/// One finding a connected AI posted to Home, as GET /v1/insights returns it:
/// `Insight` in packages/schema/src/insight.ts. Topset resolved and froze the
/// figures; every number in the headline is one of theirs. The phone only reads
/// insights; what the lifter does to one goes back as an `InsightEventRecord`.
public struct InsightRecord: Codable, Hashable, Sendable, Identifiable {
    /// The five kinds a lifter sees, each with its own colour and mark.
    public enum Kind: String, Codable, CaseIterable, Hashable, Sendable {
        case nextStep = "next_step"
        case headsUp = "heads_up"
        case win
        case yourNumbers = "your_numbers"
        case ask
    }

    public enum Status: String, Codable, Hashable, Sendable {
        case active
        case resolved
        case dismissed
        case expired
        case replaced
    }

    /// What the finding is about: `{ kind: "exercise", id: "deadlift" }`.
    public struct Topic: Codable, Hashable, Sendable {
        public var kind: String
        public var id: String
    }

    /// Temporary (`endsOn`), recurring (`series`) or persistent.
    public struct Lifecycle: Codable, Hashable, Sendable {
        public var kind: String
        public var endsOn: String?
        public var series: String?

        enum CodingKeys: String, CodingKey {
            case kind
            case endsOn = "ends_on"
            case series
        }
    }

    /// A Question's answers, and the lifter's once they tap one.
    public struct Question: Codable, Hashable, Sendable {
        public var answers: [String]
        public var answer: String?

        public init(answers: [String], answer: String?) {
            self.answers = answers
            self.answer = answer
        }
    }

    public var id: InsightID
    public var connectionID: ConnectionID
    /// "Claude", from the connection.
    public var author: String
    /// One of the nine templates, such as "trend".
    public var template: String
    public var kind: Kind
    public var topic: Topic
    public var lifecycle: Lifecycle
    /// The hero sentence.
    public var headline: String
    /// The why, on large cards and the detail screen.
    public var body: String?
    public var figures: [InsightFigureRecord]
    /// The one action row; nil for a Question, which answers in place.
    public var action: InsightActionRecord?
    public var question: Question?
    public var status: Status
    /// The lifter pinned it into their widgets.
    public var pinned: Bool
    public var createdAt: Date
    public var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case connectionID = "connection_id"
        case author
        case template
        case kind
        case topic
        case lifecycle
        case headline
        case body
        case figures
        case action
        case question
        case status
        case pinned
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
