import Contracts
import Foundation
import SwiftData

/// A workout as it was sent when no answer came: the server may hold it or not.
/// Kept in the database, because the app may be closed before the next try.
/// Only the sync engine reads or writes it, and both sides agreeing on a copy
/// clears it.
@Model
final class UnansweredSave {
    var workoutID: String
    /// Its place among the workout's sends, the oldest first.
    var order: Int
    /// `SessionRecord` as JSON.
    var recordData: Data

    init(workoutID: String, order: Int, recordData: Data) {
        self.workoutID = workoutID
        self.order = order
        self.recordData = recordData
    }

    var record: SessionRecord? {
        Diagnostics.attempt { try WireFormat.decoder().decode(SessionRecord.self, from: recordData) }
    }
}
