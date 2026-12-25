import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// Imports with names Topset wasn't sure of and the lifter hasn't looked at, newest first.
    public static var unchecked: FetchDescriptor<ImportBatch> {
        FetchDescriptor(
            predicate: #Predicate { $0.namesToCheck > 0 }, sortBy: [SortDescriptor(\.importedAt, order: .reverse)])
    }

    /// Puts every set imported under a name on another exercise: `answer` is
    /// an exercise id, or `ImportAnswers.ownExercise` for a new one of the
    /// lifter's own. The next file from the same app uses it too. Returns the
    /// lifts whose figures need `WorkoutLog.refigure(_:)`; none when nothing moved.
    public func move(_ name: ImportedName, in batch: ImportBatch, to answer: String, at date: Date = .now)
        -> Set<String>
    {
        let toOwn = answer == ImportAnswers.ownExercise
        let known = knownExercises
        guard answer != name.exerciseID, !(toOwn && name.isOwn),
            let target = toOwn ? makeOwn(name.name, for: batch) : known.first(where: { $0.id == answer })
        else { return [] }
        ImportAnswers(source: batch.source, defaults: defaults).save([name.name: answer])

        let from = name.exerciseID
        let imported = Set(name.entries)
        // Only what the import wrote: a lift the lifter has swapped since stays as they left it.
        let descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == from })
        let entries = (Diagnostics.attempt { try context.fetch(descriptor) } ?? []).filter { imported.contains($0.id) }
        let factor =
            batch.source == .macroFactor
            ? Self.loadFactor(from: known.first { $0.id == from }, to: toOwn ? nil : target) : 1
        for entry in entries {
            entry.exerciseID = target.id
            entry.name = target.name
            if factor != 1 {
                for set in entry.sets { set.loadLb = set.loadLb.map { ($0 * factor * 10).rounded() / 10 } }
            }
            guard let workout = entry.workout else { continue }
            workout.touch(at: date)
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        }
        batch.names = batch.names.map { listed in
            guard listed.id == name.id else { return listed }
            var moved = listed
            moved.exerciseID = target.id
            moved.isOwn = toOwn
            return moved
        }
        save()
        if name.isOwn { removeUnused(madeAt: batch.importedAt) }
        save()
        Diagnostics.note("imported name changed", area: "import", ["workouts": .int(entries.count)])
        return [from, target.id]
    }

    /// The lifter has looked: the names leave History, and the next file
    /// from the same app brings them in the same way.
    public func confirmNames(in batch: ImportBatch) {
        let answers = batch.names.map { ($0.name, $0.isOwn ? ImportAnswers.ownExercise : $0.exerciseID) }
        ImportAnswers(source: batch.source, defaults: defaults).save(
            Dictionary(answers, uniquingKeysWith: { _, last in last }))
        batch.names = []
        save()
    }

    /// A new exercise of the lifter's own, dated with the import so undoing it takes this one too.
    private func makeOwn(_ name: String, for batch: ImportBatch) -> CatalogExercise {
        let made = ExerciseBook.make(Self.draft(for: name), in: context, at: batch.importedAt).exercise
        Catalog.register([made])
        return made
    }

    /// MacroFactor logs two dumbbells as one weight, which the import halved
    /// for the exercise it chose: a move to or from such a lift takes that back.
    nonisolated static func loadFactor(from old: CatalogExercise?, to new: CatalogExercise?) -> Double {
        switch (old?.usesTwoDumbbells ?? false, new?.usesTwoDumbbells ?? false) {
        case (true, false): 2
        case (false, true): 0.5
        case (true, true), (false, false): 1
        }
    }
}
