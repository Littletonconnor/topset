import Foundation
import HistoryFiles
import SwiftData
import os

/// Writes an import off the main thread: its own model context on the app's
/// container, saved once, so a file of years of workouts doesn't hold up the
/// screen. The main context reads the saved rows from the same store.
actor ImportWriter {
    let modelContainer: ModelContainer
    /// Made on first use, so off the main thread.
    lazy var modelContext = ModelContext(modelContainer)

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    private static let log = Logger(subsystem: "app.topset.Topset", category: "import")

    func write(_ plan: HistoryImporter.Plan, from file: HistoryFile, fileName: String, at date: Date)
        -> HistoryImporter.Written
    {
        let batch = ImportBatch(
            source: file.source, fileName: fileName, summary: file.keeping(plan.fresh).summary(), at: date)
        modelContext.insert(batch)
        var written = HistoryImporter.write(plan, into: batch, in: modelContext)
        do {
            try modelContext.save()
        } catch {
            Self.log.error("Could not save an import: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "import.save")
        }
        // Each lift's whole history is read here, off the main thread; the main actor only writes the results.
        // The import's new exercises are registered first, so their bests are found too.
        Catalog.register(written.made)
        written.bests = ExerciseBests.find(for: written.touched, in: modelContext)
        return written
    }
}
