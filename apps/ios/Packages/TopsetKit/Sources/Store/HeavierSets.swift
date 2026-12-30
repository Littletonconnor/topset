import Contracts
import Foundation
import SwiftData
import Training

/// Heavier sets, offered and never forced: a working set went well past its
/// reps, so the sets still to come can go up.
public struct HeavierSets {
    /// Reps the set went past its target.
    public let extra: Int
    /// The heavier load, in pounds.
    public let loadLb: Double
    /// The most reps to aim for there.
    let reps: Int
    let after: WorkoutSet
    let from: Double
    let done: Int
    let hardest: Double

    /// The sets that would go up: every one left, still at the load just lifted.
    /// Logging the next set, typing a weight, changing the set or rating it too hard ends the offer.
    var waiting: [WorkoutSet] {
        guard !after.isGone, after.isLogged, after.reps == done, after.loadLb == from, after.rpe ?? 0 <= hardest
        else { return [] }
        let later = after.setsToCome
        return later.allSatisfy { !$0.isLogged && $0.loadLb == from } ? later : []
    }

    /// How many sets it is for; none once it is over.
    public var sets: Int { waiting.count }
}

extension WorkoutSet {
    /// The working sets of the lift after this one.
    fileprivate var setsToCome: [WorkoutSet] {
        (exercise?.orderedSets ?? []).drop { $0.id != id }.dropFirst().filter { $0.type.isWork }
    }
}

extension WorkoutLog {
    /// The offer after a working set, or nil when it landed near its target or
    /// the lift should stay where it is: a lighter day, a lift coming back from
    /// something that hurt, sets planned at different loads, or a lift Topset is
    /// still `learning`, whose sets already move by themselves. A lift at a
    /// percent never goes past its next heavier week.
    public func heavierSets(after set: WorkoutSet, learning: Bool) -> HeavierSets? {
        guard set.isLogged, set.type == .working, !set.loadInDoubt, let exercise = set.exercise,
            let workout = exercise.workout, !workout.deload, !learning || exercise.maxLb != nil,
            exercise.style == nil, exercise.scheme == .straight,
            let load = set.loadLb, let reps = set.reps, let target = Self.target(of: exercise, at: set),
            // Most sets end here, before anything is read.
            Double(reps) > target.reps.max,
            let catalog = Catalog.exercise(exercise.exerciseID), catalog.tracking == .weightReps,
            !SoreLift.resting(defaults).contains(exercise.exerciseID)
        else { return nil }
        let offset = appliedOffset(for: workout)
        let progress = Self.progress(before: set, in: exercise.orderedSets, target: target)
        let done = HeavierOffer.Done(
            loadLb: load, reps: reps, rpe: set.rpe.map { RatingOffset.corrected($0, applied: offset) },
            target: target.reps, hardest: target.rpe.max, changes: progress.adjustments)
        let kit = InSession.Kit(catalog.loadingType, gymInput.forLift(catalog))
        guard let next = HeavierOffer.next(after: done, ceilingLb: nextHeavierWeek(of: exercise), kit: kit)
        else { return nil }
        let offer = HeavierSets(
            extra: next.extra, loadLb: next.loadLb, reps: next.reps, after: set, from: load, done: reps,
            hardest: max(target.rpe.max, set.rpe ?? 0))
        return offer.sets > 0 ? offer : nil
    }

    /// Takes the offer: every set left goes to the heavier load. The lift's
    /// plan stays as written, so the next workout is still judged against it.
    @discardableResult
    public func take(_ offer: HeavierSets) -> LoadChange? {
        let moving = offer.waiting
        guard !moving.isEmpty, let workout = offer.after.exercise?.workout else { return nil }
        let trimmed = moving.compactMap { set in
            set.reps.flatMap { $0 > offer.reps ? (set: set, reps: $0) : nil }
        }
        let change = LoadChange(
            because: "Past the target.", loadLb: offer.loadLb, previous: moving.map { ($0, offer.from) },
            previousReps: trimmed)
        for set in moving { set.loadLb = offer.loadLb }
        for each in trimmed { each.set.reps = offer.reps }
        commit(workout)
        Diagnostics.note("heavier sets taken", area: "workout", ["sets": .int(moving.count)])
        return change
    }

    /// What the program asks of a percent lift in its next heavier week, before
    /// the max moves; nil when no heavier week is left, or off a program.
    private func nextHeavierWeek(of exercise: WorkoutExercise) -> Double? {
        guard let today = exercise.percent, let maxLb = exercise.maxLb, let slotKey = exercise.slotKey,
            let workout = exercise.workout, let id = workout.programID,
            let program = ProgramBook(context: context).findProgram(id), let plan = program.current?.plan,
            let week = program.calendar?.week(of: workout.startedAt),
            let catalog = Catalog.exercise(exercise.exerciseID)
        else { return nil }
        return plan.nextHeavierPct(slotKey: slotKey, after: week, than: today)
            .map { ProgramSpec.load(pct: $0, maxLb: maxLb, exercise: catalog, gym: gymInput) }
    }
}

extension ProgramSpec {
    /// The first percent above `today` a slot reaches in the weeks after `week` that its max holds for.
    func nextHeavierPct(slotKey: String, after week: Int, than today: Double) -> Double? {
        guard let slot = days.flatMap(\.prescriptions).first(where: { $0.slotKey == slotKey }),
            let stretch = PercentStretch.all(in: self).first(where: { $0.weeks.contains(week) })
        else { return nil }
        return stretch.weeks.lazy.filter { $0 > week && !stretch.lighter.contains($0) }
            .compactMap { pct(of: slot, in: $0) }.first { $0 > today }
    }

    private func pct(of slot: Prescription, in week: Int) -> Double? {
        guard ramp, slot.byWeek.isEmpty, let written = slot.target.percent?.pct else {
            return slot.inWeek(week).target.percent?.pct
        }
        return PercentSlot(pct: written, reps: nil, amrapLast: false)
            .week(.init(week: week, weeks: weeks, deloads: deload?.weeks ?? [])).pct
    }
}
