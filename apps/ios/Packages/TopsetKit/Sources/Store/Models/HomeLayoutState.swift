import Contracts
import Foundation
import SwiftData

/// The lifter's Home layout on this phone: one row, sent whole through the
/// outbox whenever it changes. Today's card is not part of it.
@Model
public final class HomeLayoutState {
    /// Always "home": a lifter has one layout.
    @Attribute(.unique) public var id: String
    /// `[HomeItemRecord]` as JSON, in the lifter's order.
    var itemsData: Data
    /// Nil until the lifter first edits Home.
    public var editedAt: Date?
    var cadencesRaw: [String]
    public var updatedAt: Date

    public static let rowID = "home"

    init(record: HomeLayoutRecord, at date: Date) {
        id = Self.rowID
        itemsData = Diagnostics.attempt { try WireFormat.encoder().encode(record.items) } ?? Data("[]".utf8)
        editedAt = record.editedAt
        cadencesRaw = record.cadences.map(\.rawValue)
        updatedAt = date
    }

    public var items: [HomeItemRecord] {
        Diagnostics.attempt { try WireFormat.decoder().decode(HomeItemList.self, from: itemsData).items } ?? []
    }

    public var cadences: [HomeLayoutRecord.Cadence] {
        cadencesRaw.compactMap(HomeLayoutRecord.Cadence.init(rawValue:))
    }

    public var record: HomeLayoutRecord {
        HomeLayoutRecord(items: items, editedAt: editedAt, cadences: cadences)
    }

    func apply(_ record: HomeLayoutRecord, at date: Date) {
        itemsData = Diagnostics.attempt { try WireFormat.encoder().encode(record.items) } ?? itemsData
        editedAt = record.editedAt
        cadencesRaw = record.cadences.map(\.rawValue)
        updatedAt = date
    }
}
