import Foundation

/// The lifter's Home as PUT /v1/home/layout takes it and GET returns it:
/// `HomeLayoutSpec` in packages/schema/src/home.ts. Only the lifter writes it,
/// on the phone. Today's card is not part of it: it is pinned and never moves.
public struct HomeLayoutRecord: Codable, Hashable, Sendable {
    /// The most items Home holds.
    public static let maxItems = 20

    /// When the lifter's AI looks back for Home. The server fixes it; the
    /// rest are what an older version could switch on.
    public enum Cadence: String, Codable, CaseIterable, Hashable, Sendable {
        case beforeTraining = "before_training"
        case afterTraining = "after_training"
        case weekly
        case monthly
        case endOfBlock = "end_of_block"

        /// Each week and at the end of a program.
        public static let defaults: [Self] = [.weekly, .endOfBlock]
    }

    /// The pinned charts and findings, in the lifter's order.
    public var items: [HomeItemRecord]
    /// Nil until the lifter first edits Home; until then Topset adds charts as they become eligible.
    public var editedAt: Date?
    public var cadences: [Cadence]

    public init(items: [HomeItemRecord], editedAt: Date?, cadences: [Cadence]) {
        self.items = items
        self.editedAt = editedAt
        self.cadences = cadences
    }

    enum CodingKeys: String, CodingKey {
        case items
        case editedAt = "edited_at"
        case cadences
    }

    /// Reads the layout and ignores the server's own fields, such as `updated_at`.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = try container.decode(HomeItemList.self, forKey: .items).items
        editedAt = try container.decodeIfPresent(Date.self, forKey: .editedAt)
        cadences = try container.decode([Cadence].self, forKey: .cadences)
    }

    /// Keys are never dropped: an untouched Home sends `"edited_at": null`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(items, forKey: .items)
        try container.encode(editedAt, forKey: .editedAt)
        try container.encode(cadences, forKey: .cadences)
    }
}
