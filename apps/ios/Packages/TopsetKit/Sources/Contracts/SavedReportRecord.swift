import Foundation

/// An AI's saved check-in or block review, as GET /v1/reports sends it:
/// `SavedReport` in packages/schema/src/notes.ts. The figures are the report
/// template's to read, so they stay JSON.
public struct SavedReportRecord: Decodable, Hashable, Sendable, Identifiable {
    public struct Period: Codable, Hashable, Sendable {
        public var from: String
        public var to: String
        /// "Week 3", or "Dec 7–13".
        public var label: String
    }

    /// The AI's comment on one lift.
    public struct Lift: Codable, Hashable, Sendable {
        public var exerciseID: String
        public var comment: String

        public init(exerciseID: String, comment: String) {
            self.exerciseID = exerciseID
            self.comment = comment
        }

        enum CodingKeys: String, CodingKey {
            case comment
            case exerciseID = "exercise_id"
        }
    }

    public struct Sections: Decodable, Hashable, Sendable {
        public var headline: String
        public var lifts: [Lift]
        public var volume: String?
        public var recovery: String?
        public var carryForward: [String]
        public var next: String

        enum CodingKeys: String, CodingKey {
            case headline, lifts, volume, recovery, next
            case carryForward = "carry_forward"
        }
    }

    /// The note's id: "not_" and a ULID.
    public var id: String
    public var reportID: String
    /// "weekly" or "block".
    public var kind: String
    public var period: Period
    public var sections: Sections
    /// The figures as the server froze them, re-encoded.
    public var figures: Data
    public var proposalID: String?
    public var author: String
    public var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, kind, period, sections, figures, author
        case reportID = "report_id"
        case proposalID = "proposal_id"
        case createdAt = "created_at"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        reportID = try container.decode(String.self, forKey: .reportID)
        kind = try container.decode(String.self, forKey: .kind)
        period = try container.decode(Period.self, forKey: .period)
        sections = try container.decode(Sections.self, forKey: .sections)
        figures = try JSONEncoder().encode(try container.decode(JSONValue.self, forKey: .figures))
        proposalID = try container.decodeIfPresent(String.self, forKey: .proposalID)
        author = try container.decode(String.self, forKey: .author)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}

/// GET /v1/reports.
public struct SavedReportList: Decodable, Sendable {
    public var reports: [SavedReportRecord]
}
