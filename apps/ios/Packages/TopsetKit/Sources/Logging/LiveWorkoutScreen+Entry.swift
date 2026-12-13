import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The set keypad's side of the live workout: what it's opened with, and
/// what Log does with what was typed.
extension LiveWorkoutScreen {
    /// Saves what the keypad holds and, for a set not yet logged, logs it.
    func commit(_ set: WorkoutSet, loadLb: Double?, reps: Int?, rpe: Double?) {
        log.update(set, loadLb: loadLb, reps: reps)
        if rpe != set.rpe { log.rate(set, rpe: rpe) }
        if let loadLb { carry(loadLb, after: set) }
        guard !set.isLogged else { return }
        toggle(set, via: .row)
        // The keypad had its own RPE field, so the row never asks again. A
        // warm-up's reps-left question lives only in the row.
        if set.type != .warmup { rpeSet = nil }
    }

    /// Last session's sets for every lift in the workout, read once when the
    /// lifts change, so opening the keypad never waits on a fetch.
    func loadLastSessions() {
        let ids = Array(Set(workout.exercises.map(\.exerciseID)))
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = (try? context.fetch(descriptor)) ?? []
        lastSessions = Dictionary(
            stats.map { ($0.exerciseID, (performedAt: $0.lastPerformedAt, sets: $0.lastSets)) },
            uniquingKeysWith: { first, _ in first })
        calibrating = log.calibratingLifts(in: workout)
    }

    /// A weight typed on a set fills the same kind of sets after it that
    /// have none yet, so a first time on a lift is one weight, then checks.
    private func carry(_ loadLb: Double, after set: WorkoutSet) {
        let sets = set.exercise?.orderedSets ?? []
        guard let index = sets.firstIndex(where: { $0.id == set.id }) else { return }
        for later in sets[(index + 1)...] where !later.isLogged && later.loadLb == nil && later.type == set.type {
            log.update(later, loadLb: loadLb, reps: later.reps)
        }
    }

    func entryContext(_ set: WorkoutSet) -> SetEntrySheet.Context {
        let sets = set.exercise?.orderedSets ?? [set]
        let before = sets.prefix { $0.id != set.id }.last { $0.reps != nil }
        return SetEntrySheet.Context(
            set: set,
            label: label(of: set),
            target: set.exercise.flatMap(SetEntrySheet.target),
            lastTime: showsLastTime ? lastTime(of: set) : nil,
            previous: before.map { (label: label(of: $0), loadLb: $0.loadLb, reps: $0.reps) },
            asksRPE: set.type != .warmup && RestPolicy.asksForRPE(after: set, athlete: athlete, calibrating: false),
            gym: isBarbell(set) ? athlete?.defaultGym?.input ?? .standard : nil
        )
    }

    /// A warm-up on a lift Topset isn't sure of yet, read from memory.
    func calibrating(_ set: WorkoutSet) -> Bool {
        guard set.type == .warmup, let exercise = set.exercise else { return false }
        return calibrating.contains(exercise.exerciseID)
    }

    /// The same working set last session, from before this workout began.
    private func lastTime(of set: WorkoutSet) -> (loadLb: Double?, reps: Int?)? {
        guard set.type != .warmup, let exercise = set.exercise, let started = exercise.workout?.startedAt,
            let last = lastSessions[exercise.exerciseID]
        else { return nil }
        let index = exercise.orderedSets.filter { $0.type != .warmup }.firstIndex { $0.id == set.id } ?? 0
        return Self.lastTime(index: index, sets: last.sets, performedAt: last.performedAt, started: started)
    }

    /// Working set `index` of last session, if that session came before `started`.
    static func lastTime(index: Int, sets: [SetInput], performedAt: Date, started: Date) -> (
        loadLb: Double?, reps: Int?
    )? {
        guard performedAt < started else { return nil }
        let work = sets.filter { $0.type != .warmup }
        guard index >= 0, index < work.count else { return nil }
        return (loadLb: work[index].loadLb, reps: work[index].reps)
    }

    var showsLastTime: Bool { athlete?.preferences?.showLastTime ?? true }

    func isBarbell(_ set: WorkoutSet) -> Bool {
        set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.loadingType == .barbell
    }
}
