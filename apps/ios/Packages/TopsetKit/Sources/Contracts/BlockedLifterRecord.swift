import Foundation

/// Someone the lifter blocked, listed so they can take it back.
public struct BlockedLifterRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case athleteID = "athlete_id"
        case displayName = "display_name"
    }

    public init(athleteID: String, displayName: String) {
        self.athleteID = athleteID
        self.displayName = displayName
    }
}
