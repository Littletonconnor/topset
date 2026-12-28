import Contracts
import Foundation
import SwiftData

/// A workout as this phone and the server last agreed on it. What changed on
/// this phone since, and what changed on another, is told by comparing each
/// with this copy (`SessionMerge`). One row is no workout: how far changes were
/// read (`SyncEngine.ChangesMark`). Only the sync engine reads or writes them.
@Model
final class SyncedWorkout {
    /// The workout's id.
    @Attribute(.unique) var id: String
    /// The server's revision of the copy.
    var rev: Int
    /// `SessionRecord` as JSON.
    var recordData: Data

    init(id: String, rev: Int, recordData: Data) {
        self.id = id
        self.rev = rev
        self.recordData = recordData
    }

    var record: SessionRecord? {
        Diagnostics.attempt { try WireFormat.decoder().decode(SessionRecord.self, from: recordData) }
    }
}
