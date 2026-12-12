import Foundation
import SwiftData
import os

/// Writes an import off the main thread: its own model context on the app's
/// container, saved once, so a file of years of workouts doesn't hold up the
/// screen. The main context reads the saved rows from the same store.
@ModelActor
actor ImportWriter {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "import")

    func write(_ plan: HistoryImporter.Plan, from file: HistoryFile, fileName: String, at date: Date)
        -> HistoryImporter.Written
    {
        let batch = ImportBatch(
            source: file.source, fileName: fileName, summary: file.keeping(plan.fresh).summary(), at: date)
        modelContext.insert(batch)
        let written = HistoryImporter.write(plan, into: batch, in: modelContext)
        do {
            try modelContext.save()
        } catch {
            Self.log.error("Could not save an import: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "import.save")
        }
        return written
    }
}
