import Foundation

/// GET /v1/sessions/changes: the workouts saved and deleted since the phone
/// last asked, whatever day they were on. `SessionChanges` in
/// packages/schema/src/sessionChanges.ts. A workout this build can't read is
/// counted and left out, so it never holds back the rest.
public struct SessionChangesPage: Codable, Sendable {
    public var sessions: [SessionRecord]
    /// Workouts deleted elsewhere.
    public var deleted: [String]
    /// Where the next read goes on from. Only the server can read it.
    public var marker: String
    /// Another page is waiting behind the marker.
    public var more: Bool
    /// Workouts in the answer that didn't decode.
    public var unreadable: Int

    public init(
        sessions: [SessionRecord], deleted: [String], marker: String, more: Bool = false, unreadable: Int = 0
    ) {
        self.sessions = sessions
        self.deleted = deleted
        self.marker = marker
        self.more = more
        self.unreadable = unreadable
    }

    enum CodingKeys: String, CodingKey {
        case sessions, deleted, marker, more
    }

    public init(from decoder: any Decoder) throws {
        let page = try SessionPage(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            sessions: page.sessions, deleted: try container.decode([String].self, forKey: .deleted),
            marker: try container.decode(String.self, forKey: .marker),
            more: try container.decode(Bool.self, forKey: .more), unreadable: page.unreadable)
    }
}
