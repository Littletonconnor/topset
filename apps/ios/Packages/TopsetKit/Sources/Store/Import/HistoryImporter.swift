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
    /// for sync. `resolutions` are the lifter's answers on Check names, by the
    /// file's name: an exercise id, or `ImportAnswers.ownExercise`; they are
    /// saved for the next file from the same app. Returns the batch, or nil
    /// when every workout was a duplicate.
    @discardableResult
    public func apply(
        _ file: HistoryFile, fileName: String, resolutions: [String: String] = [:], at date: Date = .now
    ) -> ImportBatch? {
        ImportAnswers(source: file.source, defaults: defaults).save(resolutions)
        var plan = Self.makePlan(file, resolutions: resolutions, snapshot: snapshot())
        guard !plan.fresh.isEmpty else { return nil }
        let summary = file.keeping(plan.fresh).summary()
        let batch = ImportBatch(source: file.source, fileName: fileName, summary: summary, at: date)
        context.insert(batch)
        var touched: Set<String> = []
        for imported in plan.fresh {
            let workout = insert(imported, batch: batch.id, plan: &plan, at: date)
            touched.formUnion(workout.exercises.map(\.exerciseID))
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        }
        WorkoutLog(context: context).rebuildStats(for: touched)
        save()
        Diagnostics.note(
            "history imported", area: "import",
            [
                "source": .name(file.source.rawValue), "workouts": .int(plan.fresh.count),
                "duplicates": .int(plan.duplicates),
            ])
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

    /// The catalog and the lifter's own exercises in this database. Read from
    /// the database rather than `Catalog`'s registry, which is shared by every
    /// container in the process and may hold exercises this one lacks.
    var knownExercises: [CatalogExercise] {
        let custom = (try? context.fetch(FetchDescriptor<CustomExercise>())) ?? []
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
