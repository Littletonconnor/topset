import Contracts
import Foundation
import HistoryFiles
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
    /// Where the lifter's answers about names are kept (`ImportAnswers`).
    let defaults: UserDefaults

    public init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
    }

    /// Adds the file's workouts, skipping ones already here, and queues each
    /// for sync, on the main actor. The app uses `importInBackground`; this
    /// one is for tests and the demo seed. Returns the batch, or nil when
    /// every workout was a duplicate.
    @discardableResult
    public func apply(_ file: HistoryFile, fileName: String, at date: Date = .now) -> ImportBatch? {
        let plan = Self.makePlan(file, snapshot: snapshot())
        guard !plan.fresh.isEmpty else { return nil }
        let batch = ImportBatch(
            source: file.source, fileName: fileName, summary: file.keeping(plan.fresh).summary(), at: date)
        context.insert(batch)
        let written = Self.write(plan, into: batch, in: context)
        Catalog.register(written.made)
        WorkoutLog(context: context).rebuildStats(for: written.touched)
        return finish(written, plan: plan, source: file.source)
    }

    /// The same import with the planning and writing off the main thread: a
    /// background model actor writes the batch, then the main actor registers
    /// the new exercises and works out the touched lifts' figures again
    /// between the frames, which the screens see once, when all are saved.
    func importInBackground(_ file: HistoryFile, fileName: String, at date: Date = .now) async -> ImportBatch? {
        let taken = snapshot()
        let plan = await Task.detached(priority: .userInitiated) {
            Self.makePlan(file, snapshot: taken)
        }.value
        guard !plan.fresh.isEmpty else { return nil }
        let writer = ImportWriter(modelContainer: context.container)
        let written = await writer.write(plan, from: file, fileName: fileName, at: date)
        Catalog.register(written.made)
        let mainThreadMs = await WorkoutLog.rebuildStatsTogether(
            for: written.touched, bests: written.bests, in: context.container)
        return finish(written, plan: plan, source: file.source, mainThreadMs: mainThreadMs)
    }

    private func finish(
        _ written: Written, plan: Plan, source: HistoryFile.Source, mainThreadMs: Double = 0
    ) -> ImportBatch? {
        save()
        Diagnostics.note(
            "history imported", area: "import",
            [
                "source": .name(source.rawValue), "workouts": .int(plan.fresh.count),
                "duplicates": .int(plan.duplicates), "lifts": .int(written.touched.count),
                "main_thread_ms": .double(mainThreadMs),
            ])
        return batch(written.batchID)
    }

    /// The import with this id, or nil once it's undone.
    func batch(_ id: String) -> ImportBatch? {
        var descriptor = FetchDescriptor<ImportBatch>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Undo on the bar right after an import.
    public func undo(_ added: Added) {
        if let batch = batch(added.batchID) { undo(batch) }
    }

    /// Removes every workout an import brought in, here and on the server,
    /// and the exercises it made that nothing else now uses.
    public func undo(_ batch: ImportBatch) {
        let id: String? = batch.id
        let madeAt = batch.importedAt
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.importID == id })
        let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        let touched = Set(workouts.flatMap(\.exercises).map(\.exerciseID))
        for workout in workouts {
            Outbox.enqueue(.deleteSession, recordID: workout.id, in: context)
            context.delete(workout)
        }
        context.delete(batch)
        KeptValues(defaults).takeBack(SyncEngine.importKey(batch.id))
        save()
        removeUnused(madeAt: madeAt)
        WorkoutLog(context: context).rebuildStats(for: touched)
        save()
    }

    /// Deletes the lifter's own exercises made at `date`, the import's time,
    /// when no workout or program names them any more.
    func removeUnused(madeAt date: Date) {
        let made = Diagnostics.attempt {
            try context.fetch(FetchDescriptor<CustomExercise>(predicate: #Predicate { $0.createdAt == date }))
        }
        guard let made, !made.isEmpty else { return }
        let planned = Set(
            (Diagnostics.attempt { try context.fetch(FetchDescriptor<ProgramVersion>()) } ?? []).flatMap { version in
                version.plan.days.flatMap { $0.prescriptions.map(\.exerciseID) }
            })
        let unused = made.filter { !planned.contains($0.id) && !isLogged($0.id) }
        for exercise in unused {
            Outbox.enqueue(.deleteExercise, recordID: exercise.id, in: context)
            context.delete(exercise)
        }
        Catalog.unregister(Set(unused.map(\.id)))
    }

    /// Whether any workout still names the exercise: one counted query, not a
    /// read of every logged exercise.
    private func isLogged(_ exerciseID: String) -> Bool {
        let descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        return (Diagnostics.attempt { try context.fetchCount(descriptor) } ?? 0) > 0
    }

    /// Imports, newest first: what Settings › Import history lists.
    public static var history: FetchDescriptor<ImportBatch> {
        FetchDescriptor(sortBy: [SortDescriptor(\.importedAt, order: .reverse)])
    }

    /// The catalog and the lifter's own exercises in this database. Read from
    /// the database rather than `Catalog`'s registry, which is shared by every
    /// container in the process and may hold exercises this one lacks.
    var knownExercises: [CatalogExercise] {
        let custom = Diagnostics.attempt { try context.fetch(FetchDescriptor<CustomExercise>()) } ?? []
        return Catalog.all + custom.map(\.exercise)
    }

    nonisolated static func minute(_ date: Date) -> Date {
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
