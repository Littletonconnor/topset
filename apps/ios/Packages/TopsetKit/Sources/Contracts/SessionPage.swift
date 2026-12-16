import Foundation

/// GET /v1/sessions: one window of workouts, and the date of the newest one
/// before it, so a phone restoring an account pages straight back through
/// the lifter's history. A workout this build can't read is left out and
/// counted, so one odd workout never hides the rest.
public struct SessionPage: Codable, Sendable {
    public var sessions: [SessionRecord]
    /// "2026-11-28": the newest workout before the window; nil when there is none.
    public var earlier: String?
    /// Workouts in the answer that didn't decode.
    public var unreadable: Int

    public init(sessions: [SessionRecord], earlier: String?, unreadable: Int = 0) {
        self.sessions = sessions
        self.earlier = earlier
        self.unreadable = unreadable
    }

    enum CodingKeys: String, CodingKey {
        case sessions, earlier
    }

    /// Decodes to nothing; reading one moves past an element that failed.
    private struct Skipped: Decodable {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var items = try container.nestedUnkeyedContainer(forKey: .sessions)
        var sessions: [SessionRecord] = []
        var unreadable = 0
        while !items.isAtEnd {
            if let record = try? items.decode(SessionRecord.self) {
                sessions.append(record)
            } else {
                // A failed decode leaves the cursor where it was.
                _ = try items.decode(Skipped.self)
                unreadable += 1
            }
        }
        let earlier = try container.decodeIfPresent(String.self, forKey: .earlier)
        self.init(sessions: sessions, earlier: earlier, unreadable: unreadable)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sessions, forKey: .sessions)
        try container.encode(earlier, forKey: .earlier)
    }
}
