import Foundation
import SwiftData
import Training
import os

/// Brings another app's history onto the phone, and takes it back out. Each
/// imported workout is a finished workout like any other: it syncs, counts
/// toward progress and bests, and History shows it.
@MainActor
public struct HistoryImporter {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "import")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// What an import would bring in, shown before the lifter confirms.
    public struct Preview: Sendable, Equatable {
        public var summary: HistoryFile.Summary
        /// Workouts already on the phone (same start time), left out.
        public var duplicates: Int
        /// Names no catalog exercise matches; each becomes the lifter's own.
        public var newExercises: [String]
    }

    public func preview(_ file: HistoryFile) -> Preview {
        let fresh = file.workouts.filter { !existingStarts.contains(Self.minute($0.startedAt)) }
        let match = ExerciseMatch(knownExercises)
        let names = fresh.flatMap(\.exercises).filter { resolve($0, using: match) == nil }.map(\.name)
        let kept = HistoryFile(
            source: file.source, workouts: fresh, skippedRows: file.skippedRows, needsUnit: file.needsUnit)
        return Preview(
            summary: kept.summary(),
            duplicates: file.workouts.count - fresh.count,
            newExercises: Array(Set(names)).sorted()
        )
    }

    /// Adds the file's workouts, skipping ones already here, and queues each
    /// for sync. Returns the batch, or nil when every workout was a duplicate.
    @discardableResult
    public func apply(_ file: HistoryFile, fileName: String, at date: Date = .now) -> ImportBatch? {
        let starts = existingStarts
        let fresh = file.workouts.filter { !starts.contains(Self.minute($0.startedAt)) }
        guard !fresh.isEmpty else { return nil }
        let kept = HistoryFile(
            source: file.source, workouts: fresh, skippedRows: file.skippedRows, needsUnit: file.needsUnit)
        let batch = ImportBatch(source: file.source, fileName: fileName, summary: kept.summary(), at: date)
        context.insert(batch)
        var match = ExerciseMatch(knownExercises)
        var touched: Set<String> = []
        for imported in fresh {
            let workout = insert(imported, batch: batch.id, match: &match, at: date)
            touched.formUnion(workout.exercises.map(\.exerciseID))
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        }
        WorkoutLog(context: context).rebuildStats(for: touched)
        save()
        return batch
    }

    /// Removes every workout an import brought in, here and on the server.
    public func undo(_ batch: ImportBatch) {
        let id: String? = batch.id
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.importID == id })
        let workouts = (try? context.fetch(descriptor)) ?? []
        let touched = Set(workouts.flatMap(\.exercises).map(\.exerciseID))
        for workout in workouts {
            Outbox.enqueue(.deleteSession, recordID: workout.id, in: context)
            context.delete(workout)
        }
        context.delete(batch)
        save()
        WorkoutLog(context: context).rebuildStats(for: touched)
        save()
    }

    /// Imports, newest first: what Settings › Import history lists.
    public static var history: FetchDescriptor<ImportBatch> {
        FetchDescriptor(sortBy: [SortDescriptor(\.importedAt, order: .reverse)])
    }

    /// Start times of the workouts already on the phone, to the minute.
    private var existingStarts: Set<Date> {
        let workouts = (try? context.fetch(FetchDescriptor<Workout>())) ?? []
        return Set(workouts.map { Self.minute($0.startedAt) })
    }

    /// The catalog and the lifter's own exercises in this database. Read from
    /// the database rather than `Catalog`'s registry, which is shared by every
    /// container in the process and may hold exercises this one lacks.
    var knownExercises: [CatalogExercise] {
        let custom = (try? context.fetch(FetchDescriptor<CustomExercise>())) ?? []
        return Catalog.all + custom.map(\.exercise)
    }

    static func minute(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded(.down) * 60)
    }

    func save() {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save an import: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "import.save")
        }
    }
}
