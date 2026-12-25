import Contracts
import Foundation
import HistoryFiles
import SwiftData

/// One file brought in from another app. Its workouts carry its id, so the
/// whole import can be undone in one step from Settings › Import history.
@Model
public final class ImportBatch {
    /// "imp_" and a ULID. Phone-only: the server sees the workouts, not the batch.
    @Attribute(.unique) public var id: String
    var sourceRaw: String
    /// The file's name as the lifter picked it, "strong_workouts.csv".
    public var fileName: String
    public var importedAt: Date
    public var workoutCount: Int
    public var setCount: Int
    /// The first and last workout dates in the file, "2024-03-02".
    public var firstDate: String
    public var lastDate: String
    /// How many imported names wait under Names to check, for a query to find.
    public private(set) var namesToCheck = 0
    /// Those names as JSON: SwiftData can't store a list of records with
    /// their own lists as a composite attribute.
    private var namesData: Data?

    init(source: HistoryFile.Source, fileName: String, summary: HistoryFile.Summary, at date: Date) {
        id = "imp_" + ULID.make(at: date)
        sourceRaw = source.rawValue
        self.fileName = fileName
        importedAt = date
        workoutCount = summary.workouts
        setCount = summary.sets
        firstDate = summary.firstDate
        lastDate = summary.lastDate
    }

    public var source: HistoryFile.Source {
        HistoryFile.Source(rawValue: sourceRaw) ?? .csv
    }

    /// The names Topset wasn't sure of, most sets first; empty once the lifter has looked.
    public internal(set) var names: [ImportedName] {
        get {
            namesData.flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode([ImportedName].self, from: data) }
            } ?? []
        }
        set {
            namesToCheck = newValue.count
            namesData = newValue.isEmpty ? nil : Diagnostics.attempt { try JSONEncoder().encode(newValue) }
        }
    }
}
