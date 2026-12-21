/// A league's last finished week: when it ran and its top three, people who tie sharing a place.
public struct LastWeekRecord: Codable, Hashable, Sendable {
    public struct Place: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        public var displayName: String
        public var me: Bool
        public var score: Double
        /// 1 to 3.
        public var place: Int

        public var id: String { athleteID }

        enum CodingKeys: String, CodingKey {
            case me, score, place
            case athleteID = "athlete_id"
            case displayName = "display_name"
        }
    }

    public var from: String
    public var to: String
    public var places: [Place]
}
