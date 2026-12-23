import Contracts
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
    /// Where the lifter's answers about names are kept (`ImportAnswers`).
    let defaults: UserDefaults

    public init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
    }

    /// What an import would bring in, shown before the lifter confirms.
    public struct Preview: Sendable, Equatable {
        public var summary: HistoryFile.Summary
        /// Workouts already on the phone (same day, mostly the same sets), left out.
        public var duplicates: Int
        /// Distinct names that matched an exercise with no question.
        public var matched: Int
        /// Names that probably mean an exercise, with the best guess, for the
        /// lifter to confirm or change. Imported with the guess if left alone.
        public var checks: [NameCheck]
        /// Names nothing is close to; each becomes the lifter's own exercise.
        public var newExercises: [String]
        /// The e1RM each main lift starts from, and the set behind it.
        public var starting: [StartingNumber]
    }

    /// An imported name to confirm: "DB Incline Press" → Incline Dumbbell Press?
    public struct NameCheck: Sendable, Hashable, Identifiable {
        public var name: String
        /// Sets the file logs under this name, so the lifter sees what's at stake.
        public var sets: Int
        public var guess: CatalogExercise?
        public var id: String { name }
    }

    public func preview(_ file: HistoryFile, resolutions: [String: String] = [:]) -> Preview {
        Self.preview(file, resolutions: resolutions, snapshot: snapshot())
    }

    /// The preview from a snapshot, off the main actor: matching every name
    /// and comparing every workout takes too long for a tap on a big file.
    public nonisolated static func preview(
        _ file: HistoryFile, resolutions: [String: String], snapshot: Snapshot
    ) -> Preview {
        let plan = makePlan(file, resolutions: resolutions, snapshot: snapshot)
        let kept = file.keeping(plan.fresh)
        var checks: [String: NameCheck] = [:]
        var new: Set<String> = []
        var matched: Set<String> = []
        for item in plan.fresh.flatMap(\.exercises) {
            switch plan.names[ExerciseMatch.normalized(item.name)] {
            case .check(let guess):
                checks[item.name, default: NameCheck(name: item.name, sets: 0, guess: guess)].sets += item.sets.count
            case .own: new.insert(item.name)
            case .exercise, nil: matched.insert(item.name)
            }
        }
        return Preview(
            summary: kept.summary(),
            duplicates: plan.duplicates,
            matched: matched.count,
            checks: checks.values.sorted { $0.sets > $1.sets || ($0.sets == $1.sets && $0.name < $1.name) },
            newExercises: new.sorted(),
            starting: Self.startingNumbers(plan)
        )
    }

    /// Adds the file's workouts, skipping ones already here, and queues each
    /// for sync, on the main actor. The app uses `importInBackground`; this
    /// one is for tests and the demo seed. `resolutions` are the lifter's
    /// answers on Check names, by the file's name: an exercise id, or
    /// `ImportAnswers.ownExercise`; they are saved for the next file from the
    /// same app. Returns the batch, or nil when every workout was a duplicate.
    @discardableResult
    public func apply(
        _ file: HistoryFile, fileName: String, resolutions: [String: String] = [:], at date: Date = .now
    ) -> ImportBatch? {
        ImportAnswers(source: file.source, defaults: defaults).save(resolutions)
        let plan = Self.makePlan(file, resolutions: resolutions, snapshot: snapshot())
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
    /// the new exercises and works out the touched lifts' figures again, one
    /// lift at a time with a yield between, so the screen keeps drawing.
    public func importInBackground(
        _ file: HistoryFile, fileName: String, resolutions: [String: String] = [:], at date: Date = .now
    ) async -> ImportBatch? {
        ImportAnswers(source: file.source, defaults: defaults).save(resolutions)
        let taken = snapshot()
        let plan = await Task.detached(priority: .userInitiated) {
            Self.makePlan(file, resolutions: resolutions, snapshot: taken)
        }.value
        guard !plan.fresh.isEmpty else { return nil }
        let writer = ImportWriter(modelContainer: context.container)
        let written = await writer.write(plan, from: file, fileName: fileName, at: date)
        Catalog.register(written.made)
        let log = WorkoutLog(context: context)
        for id in written.touched.sorted() {
            log.rebuildStats(for: [id], bests: written.bests)
            await Task.yield()
        }
        return finish(written, plan: plan, source: file.source)
    }

    private func finish(_ written: Written, plan: Plan, source: HistoryFile.Source) -> ImportBatch? {
        save()
        Diagnostics.note(
            "history imported", area: "import",
            [
                "source": .name(source.rawValue), "workouts": .int(plan.fresh.count),
                "duplicates": .int(plan.duplicates),
            ])
        let id = written.batchID
        var descriptor = FetchDescriptor<ImportBatch>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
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
        save()
        removeUnused(madeAt: madeAt)
        WorkoutLog(context: context).rebuildStats(for: touched)
        save()
    }

    /// Deletes the lifter's own exercises made at `date`, the import's time,
    /// when no workout or program names them any more.
    private func removeUnused(madeAt date: Date) {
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
