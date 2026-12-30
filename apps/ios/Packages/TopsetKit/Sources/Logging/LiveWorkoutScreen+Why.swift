import Contracts
import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// Whether the ⋯ menu offers Why this weight, asked each time the lift draws.
    func hasWhy(_ entry: WorkoutProgress.Entry) -> Bool {
        let item = entry.exercise
        // A HIIT workout's weight is the lifter's own.
        if item.isCircuit { return false }
        return item.targetReason != nil || learning(item).map { $0 != .calibrated } == true
            || ExerciseMenu.onBlocks(entry, gym: gym)
    }

    /// What Why this weight reads for a lift, from what the workout read when it opened.
    func whyFacts(_ entry: WorkoutProgress.Entry) -> WhyThisWeight.Facts {
        let item = entry.exercise
        let id = item.exerciseID
        let calibration = calibrations[id]
        let history = decided[id]
        let last = history.flatMap { $0.because == item.targetReason ? $0 : nil }
        let today = today(entry, oneSetAtATime: last?.oneSetAtATime ?? false)
        let lastSets = Self.judged(history?.lastSets ?? [], topSetOnly: Self.isTopSetOnly(item))
        var facts = WhyThisWeight.Facts(
            learning: learning(item),
            source: calibration?.source,
            fromName: calibration?.fromExerciseId.flatMap { Catalog.exercise($0)?.name },
            hasLoad: today != nil,
            reps: item.repRange,
            rpe: item.rpeRange,
            reason: item.targetReason,
            decision: last?.decision,
            oneSetAtATime: last?.oneSetAtATime ?? false,
            deload: item.workout?.deload ?? false,
            back: backFromBreak.contains(id),
            onBlocks: ExerciseMenu.onBlocks(entry, gym: gym),
            linear: isLinear(id),
            effort: effort
        )
        facts.todayLb = today
        facts.plannedLb = item.targetLoadLb
        facts.lastLb = lastSets.compactMap(\.loadLb).max().flatMap { $0 > 0 ? $0 : nil }
        facts.lastReps = lastSets.compactMap(\.reps)
        facts.plannedSets = item.plannedSets
        facts.nextLb = nextLoad(after: today, of: id)
        facts.earnedLb = history?.nextLoadLb
        facts.climbs =
            item.measure == nil && item.loadMode != .repsOnly && !item.columns.columns.contains(.load(.assist))
        if case .double = athlete?.preferences?.progressionRule ?? .double() {} else { facts.movesByReps = false }
        facts.addsWeight = item.loadMode == .added
        facts.setBySet = item.isSetBySet
        facts.topSetOnly = Self.isTopSetOnly(item)
        facts.percent = percent(item)
        return facts
    }

    /// The weight on the next working set, or the heaviest when the sets are meant to differ.
    private func today(_ entry: WorkoutProgress.Entry, oneSetAtATime: Bool) -> Double? {
        let item = entry.exercise
        let work = entry.sets.filter(\.type.isWork)
        if oneSetAtATime { return work.compactMap(\.loadLb).max() ?? item.targetLoadLb }
        if item.isSetBySet || Self.isTopSetOnly(item), let target = item.targetLoadLb { return target }
        return work.first { !$0.isLogged }?.loadLb ?? item.targetLoadLb
    }

    /// Nil once Topset knows the lift. A percent of a max the lifter knows leaves nothing to find.
    private func learning(_ item: WorkoutExercise) -> CalibrationState? {
        item.maxLb == nil ? calibrations[item.exerciseID]?.state : nil
    }

    private static func isTopSetOnly(_ item: WorkoutExercise) -> Bool { item.scheme == .topBackoff }

    /// The sets the progression rule read last time: all of them, or the heaviest of a top set and back-offs.
    static func judged(_ sets: [SetInput], topSetOnly: Bool) -> [SetInput] {
        let work = sets.filter { ($0.type == .working || $0.type == .failure) && $0.reps != nil }
        guard topSetOnly else { return work }
        return work.max { ($0.loadLb ?? 0) < ($1.loadLb ?? 0) }.map { [$0] } ?? []
    }

    /// The next weight up in this gym, by the lifter's own steps.
    private func nextLoad(after load: Double?, of id: String) -> Double? {
        guard let load, load > 0, let exercise = Catalog.exercise(id) else { return nil }
        let step = Loads.step(for: exercise.loadingType, steps: athlete?.preferences?.steps ?? .standard)
        return Loads.next(after: load, step: step, loadingType: exercise.loadingType, gym: gym.forLift(exercise))
    }

    /// The max behind a percent lift's weight and the weeks it holds for; nil
    /// when something else set today's weight, such as a lighter day.
    private func percent(_ item: WorkoutExercise) -> WhyThisWeight.Percent? {
        guard let pct = item.percent, let maxLb = item.maxLb, let planned = item.targetLoadLb,
            let exercise = Catalog.exercise(item.exerciseID),
            abs(ProgramSpec.load(pct: pct, maxLb: maxLb, exercise: exercise, gym: gym) - planned) < 0.5
        else { return nil }
        var percent = WhyThisWeight.Percent(
            pct: pct, maxLb: maxLb, plannedLb: planned, nextMaxLb: LifterMax.next(after: maxLb, for: exercise),
            pastReps: item.amrapLast)
        let weeks = item.slotKey.flatMap { percentWeeks[$0] } ?? []
        // A max changed since the workout started gives other weights from here on.
        if let plan, let now = weeks.first(where: { $0.week == plan.week }), abs(now.loadLb - planned) < 0.5 {
            percent.week = plan.week
            percent.weeks = weeks
        }
        return percent
    }

    /// A new lifter's barbell compound adds weight before reps.
    private func isLinear(_ id: String) -> Bool {
        guard let catalog = Catalog.exercise(id) else { return false }
        return linearFor(
            experience: athlete?.experience.rawValue, loadingType: catalog.loadingType,
            compound: catalog.mechanic == .compound)
    }
}
