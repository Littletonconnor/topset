import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// A workout already on the phone, reduced to what duplicates compare.
    struct Existing: Sendable {
        var start: Date
        var localDate: String
        var sets: [WorkingSet]
    }

    /// One working set: which exercise, how heavy, how many.
    struct WorkingSet: Equatable, Sendable {
        var exerciseID: String
        var loadLb: Double?
        var reps: Int
    }

    /// The share of working sets that must agree for two workouts on one day to be the same.
    nonisolated static let sameShare = 0.8

    func existingWorkouts() -> [Existing] {
        let workouts = Diagnostics.attempt { try context.fetch(FetchDescriptor<Workout>()) } ?? []
        return workouts.map { workout in
            let sets = workout.exercises.flatMap { exercise in
                exercise.orderedSets.filter { $0.isLogged && $0.type.isWork }.compactMap { set in
                    set.reps.map { WorkingSet(exerciseID: exercise.exerciseID, loadLb: set.loadLb, reps: $0) }
                }
            }
            return Existing(start: workout.startedAt, localDate: workout.localDate, sets: sets)
        }
    }

    /// The same workout when it starts in the same minute, or falls on the
    /// same local day with at least 80% of working sets the same. Works across
    /// apps and for files with no start time.
    nonisolated static func isDuplicate(_ workout: HistoryFile.Workout, of existing: Existing, plan: Plan) -> Bool {
        if minute(workout.startedAt) == minute(existing.start) { return true }
        guard LocalDate.string(for: workout.startedAt, calendar: .current) == existing.localDate else { return false }
        let imported = workout.exercises.flatMap { item in
            let id = plan.exercise(for: item)?.id ?? "own:" + ExerciseMatch.normalized(item.name)
            return item.sets.filter { !$0.isWarmup }.map {
                WorkingSet(exerciseID: id, loadLb: $0.loadLb, reps: $0.reps)
            }
        }
        let larger = max(imported.count, existing.sets.count)
        guard larger > 0 else { return true }
        var unmatched = existing.sets
        var same = 0
        for set in imported {
            if let index = unmatched.firstIndex(where: { Self.same(set, $0) }) {
                unmatched.remove(at: index)
                same += 1
            }
        }
        return Double(same) / Double(larger) >= sameShare
    }

    /// Same exercise, exact reps, and loads within 1 lb or 1%, whichever is larger.
    nonisolated static func same(_ imported: WorkingSet, _ existing: WorkingSet) -> Bool {
        guard imported.exerciseID == existing.exerciseID, imported.reps == existing.reps else { return false }
        switch (imported.loadLb, existing.loadLb) {
        case (nil, nil): return true
        case (let new?, let old?): return abs(new - old) <= max(1, max(new, old) * 0.01)
        default: return false
        }
    }
}
