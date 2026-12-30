import Contracts
import Foundation
import Training

/// The load a program day's lift opens at, and why: the week's own load when
/// it names one, else the next load from the lifter's log, else the plan's,
/// else a light first guess for a lift with no history, made lighter in a
/// deload or after weeks away. A load earned at another rep range is worked
/// out again for today's. The workout, Today, the program's week and the
/// Home Screen widget all read it, so a lift has one weight everywhere on the
/// same day.
@MainActor
struct OpeningLoad {
    var loadLb: Double?
    var because: String?
    /// The reps to aim for when the load was worked out for a new range.
    private var aim: Int?
    /// The sets that differ from the rest, while the load is the one the rule gave them with.
    private var climb = Climb()
    /// The percent the load is, of the lifter's max, when that is all that set it.
    private(set) var percent: (pct: Double, maxLb: Double)?
    /// A percent with no max yet: the first workout finds one.
    private(set) var findsMax = false
    /// The harder lift that moved the load up, in Today's few words.
    private(set) var fromHarder: String?
    /// Fewer reps on the way back from something that hurt, on a lift with no weight to take off.
    private var repShare = 1.0
    /// The program's own sets, when they differ, and what turns them into weights.
    let doses: [BySet.Dose]
    let kit: (loadingType: LoadingType, gym: GymInput)

    init(
        _ slot: SessionPlan.Slot, exercise: CatalogExercise, stats: ExerciseStats?, gym: GymInput, on date: Date,
        log: WorkoutLog
    ) {
        let gym = gym.forLift(exercise)
        doses = slot.prescription.doses
        kit = (exercise.loadingType, gym)
        var first: String?
        var known = stats?.nextLoadLb ?? slot.prescription.target.loadLb
        // Read only for a lift with no history and no load in the plan.
        let plan = slot.prescription
        if known == nil, stats == nil, slot.loadLb == nil {
            known = log.firstLoad(exercise, target: (plan.reps?.max, plan.rpe?.max), gym: gym, on: date)
            if known != nil { first = WorkoutLog.firstLoadReason }
        }
        // The rule's load belongs to the range it was earned at.
        let target = plan.reps.map {
            RangeFit.Target(reps: Bounds(min: $0.min, max: $0.max), rpeMax: plan.rpe?.max ?? 9)
        }
        let fit = target.flatMap { stats?.fit($0, exercise: exercise, gym: gym) }
        known = fit?.loadLb ?? known
        let planned = slot.load(from: known)
        loadLb =
            slot.loadPct == 0
            ? planned : planned.map { Loads.snap($0, loadingType: exercise.loadingType, gym: gym) }
        let isRule = slot.loadLb == nil && slot.loadPct == 0 && stats?.nextLoadLb != nil
        because = isRule ? fit?.because ?? stats?.because : first
        aim = loadLb == fit?.loadLb ? fit?.reps : nil
        if let stats, isRule, fit == nil, plan.scheme != .topBackoff, doses.isEmpty { climb = stats.nextClimb }
        if slot.loadLb == nil, let written = plan.target.percent {
            openAtPercent(slot, of: written, exercise: exercise, gym: gym)
        } else if slot.loadLb == nil, slot.loadPct == 0, stats?.nextLoadLb != nil || plan.target.loadLb == nil {
            // Never lighter than a harder version of the lift shows; a weight the plan names stays.
            let target = (reps: plan.reps.map { Bounds(min: $0.min, max: $0.max) }, rpeMax: plan.rpe?.max)
            if let start = log.startFromHarder(exercise, over: loadLb, target: target, at: (gym, date)) {
                loadLb = start.loadLb
                because = start.because
                fromHarder = start.short
                aim = nil
                climb = Climb()
            }
        }
        // On the way back from something that hurt, its own steps set the weight.
        if let back = SoreLift.step(exercise, gym: gym, in: log, on: date) {
            let lighter = [back.loadLb, slot.loadPct < 0 ? loadLb : nil].compactMap { $0 }.min()
            loadLb = lighter ?? loadLb
            because = back.because
            repShare = back.share
            aim = nil
            climb = Climb()
            percent = nil
            fromHarder = nil
            return
        }
        // Weeks away: the first load back is lighter, and says why.
        guard let base = loadLb, let last = stats?.lastPerformedAt else { return }
        let back = SessionStart.afterLayoff(
            base, dates: (LocalDate.string(for: last), LocalDate.string(for: date)),
            kit: InSession.Kit(exercise.loadingType, gym, assisted: exercise.tracking == .assistedReps))
        guard back.because != nil else { return }
        loadLb = back.loadLb
        because = back.because
        aim = nil
        climb = Climb()
        percent = nil
        fromHarder = nil
    }

    /// A percent of the lifter's max, and nothing the log earned: the max
    /// moves, not the weight. With no max yet, the first workout works up to a
    /// hard set of 5 that gives one.
    private mutating func openAtPercent(
        _ slot: SessionPlan.Slot, of written: (pct: Double, maxLb: Double?), exercise: CatalogExercise, gym: GymInput
    ) {
        guard let max = written.maxLb else {
            because = MaxText.firstWorkout
            findsMax = true
            return
        }
        let pct = written.pct * Double(100 + slot.loadPct) / 100
        loadLb = ProgramSpec.load(pct: pct, maxLb: max, exercise: exercise, gym: gym)
        because = MaxText.because(written.pct, of: max, pastReps: slot.prescription.amrapLast)
        aim = nil
        // Made lighter for the day, it is no longer the percent it says.
        percent = slot.loadPct == 0 ? (written.pct, max) : nil
        if percent == nil { because = nil }
    }

    /// The same sets with a share of their reps.
    static func fewer(_ rows: [Prefill.Row], share: Double) -> [Prefill.Row] {
        rows.map { row in
            var fewer = row
            fewer.reps = row.reps.map { WayBack.reps(from: $0, share: share) }
            return fewer
        }
    }

    /// The rows the lift opens with: last time's reps at last time's load,
    /// kept inside today's range, its first sets heavier while it climbs one set at a time, or the reps its load was worked out for.
    func rows(_ plan: PrescriptionInput, stats: ExerciseStats?) -> [Prefill.Row] {
        if let rowsBySet { return repShare < 1 ? Self.fewer(rowsBySet, share: repShare) : rowsBySet }
        let rows = Prefill.workingSets(
            .init(sets: plan.sets, reps: plan.reps, loadLb: loadLb, climb: climb), last: stats?.lastSets ?? [])
        if repShare < 1 {
            return Self.fewer(rows, share: repShare)
        }
        if percent != nil || findsMax {
            let reps = findsMax ? 5 : plan.reps.map { Int($0.min) }
            return rows.map { row in
                var asked = row
                asked.reps = reps ?? row.reps
                return asked
            }
        }
        guard let aim else { return rows }
        return rows.map { row in
            var fitted = row
            fitted.reps = aim
            return fitted
        }
    }
}

extension ExerciseStats {
    /// The load and reps for a range the lift wasn't last done in, or nil
    /// when it was, or when the next load fits the new range as it is.
    func fit(_ target: RangeFit.Target, exercise: CatalogExercise, gym: GymInput) -> RangeFit.Fit? {
        guard let nextLoadLb, exercise.tracking == .weightReps, target.reps != nextReps else { return nil }
        return RangeFit.fit(
            nextLoadLb, last: lastSets, target: target, kit: InSession.Kit(exercise.loadingType, gym))
    }
}

extension LoadTarget {
    /// The same kind of target at the load, time or distance the workout
    /// opens with. A lift with no load yet keeps the plan's words.
    func opening(at loadLb: Double?, measure: MeasureRange?) -> LoadTarget {
        switch self {
        case .load, .percentOfE1RM, .rpe:
            return loadLb.map { .load(lb: $0) } ?? self
        case .bodyweight(let added):
            return .bodyweight(addedLb: loadLb.flatMap { $0 > 0 ? $0 : nil } ?? added)
        case .assisted(let help):
            return .assisted(assistLb: loadLb ?? help)
        case .time(let seconds, let maxSeconds, let load):
            guard let next = measure?.seconds else {
                return .time(seconds: seconds, maxSeconds: maxSeconds, loadLb: loadLb ?? load)
            }
            return .time(seconds: Int(next.min), maxSeconds: Int(next.max), loadLb: loadLb ?? load)
        case .distance(let meters, let maxMeters, let load, let seconds):
            guard let next = measure?.distanceM else {
                return .distance(meters: meters, maxMeters: maxMeters, loadLb: loadLb ?? load, seconds: seconds)
            }
            return .distance(meters: next.min, maxMeters: next.max, loadLb: loadLb ?? load, seconds: seconds)
        }
    }
}
