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
    func commit(_ set: WorkoutSet, _ values: SetEntry.Values) {
        log.update(set, loadLb: values.loadLb, reps: values.reps)
        if values.durationS != nil || values.distanceM != nil {
            log.measure(set, durationS: values.durationS, distanceM: values.distanceM)
        }
        let firstRating = Self.isFirstRating(was: set.rpe, now: values.rpe)
        if values.rpe != set.rpe { log.rate(set, rpe: values.rpe) }
        if let loadLb = values.loadLb { carry(loadLb, after: set) }
        // The keypad had its own RPE field, so the row never asks again.
        if rpeSet?.id == set.id { rpeSet = nil }
        guard !set.isLogged else {
            // RPE added after the check moves the sets still to come, as logging
            // does. A correction never moves them again.
            if firstRating, set.rpe != nil { adjustLoads(after: set) }
            return
        }
        if hold?.setID == set.id { hold = nil }
        toggle(set, via: .row, timing: false)
        rpeSet = nil
    }

    /// True when the keypad gives a set its first RPE, not a correction.
    static func isFirstRating(was: Double?, now: Double?) -> Bool {
        was == nil && now != nil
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
        let columns = set.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight)
        let before = sets.prefix { $0.id != set.id }.last { columns.isComplete($0.input, needsWeight: false) }
        return SetEntrySheet.Context(
            set: set,
            label: label(of: set),
            target: set.exercise.flatMap(SetEntrySheet.target),
            lastTime: showsLastTime ? lastTime(of: set) : nil,
            previous: before.map { (label: label(of: $0), set: $0.input) },
            columns: columns,
            asksRPE: RestPolicy.asksForRPE(after: set, athlete: athlete),
            gym: isBarbell(set) ? athlete?.defaultGym?.input ?? .standard : nil
        )
    }

    /// The same working set last session, from before this workout began.
    private func lastTime(of set: WorkoutSet) -> SetInput? {
        guard set.type != .warmup, let exercise = set.exercise, let started = exercise.workout?.startedAt,
            let last = lastSessions[exercise.exerciseID]
        else { return nil }
        let index = exercise.orderedSets.filter { $0.type != .warmup }.firstIndex { $0.id == set.id } ?? 0
        return Self.lastTime(index: index, sets: last.sets, performedAt: last.performedAt, started: started)
    }

    /// Working set `index` of last session, if that session came before `started`.
    static func lastTime(index: Int, sets: [SetInput], performedAt: Date, started: Date) -> SetInput? {
        guard performedAt < started else { return nil }
        let work = sets.filter { $0.type != .warmup }
        guard index >= 0, index < work.count else { return nil }
        return work[index]
    }

    /// The first number a set still needs before it can log, as the keypad
    /// field to open on; nil when it has them all.
    func missingField(_ set: WorkoutSet) -> SetEntry.Field? {
        guard let exercise = set.exercise else { return nil }
        let columns = exercise.columns
        let input = set.input
        if columns.isComplete(input, needsWeight: SetEntrySheet.needsWeight(set)) { return nil }
        if columns.hasLoad, input.loadLb == nil, SetEntrySheet.needsWeight(set) { return .weight }
        return columns.columns.lazy.map(SetEntry.Field.init).first { $0 != .weight } ?? .reps
    }

    var showsLastTime: Bool { athlete?.preferences?.showLastTime ?? true }

    func isBarbell(_ set: WorkoutSet) -> Bool {
        set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.loadingType == .barbell
    }
}
