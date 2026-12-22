import Contracts
import Foundation
import Training

/// The load a program day's lift opens at, and why: the week's own load when
/// it names one, else the next load from the lifter's log, else the plan's,
/// else a light first guess for a lift with no history, made lighter in a
/// deload or after weeks away. The workout, Today, the program's week and the
/// Home Screen widget all read it, so a lift has one weight everywhere on the
/// same day.
@MainActor
struct OpeningLoad {
    var loadLb: Double?
    var because: String?

    init(
        _ slot: SessionPlan.Slot, exercise: CatalogExercise, stats: ExerciseStats?, gym: GymInput, on date: Date,
        log: WorkoutLog
    ) {
        var first: String?
        var known = stats?.nextLoadLb ?? slot.prescription.target.loadLb
        // Read only for a lift with no history and no load in the plan.
        if known == nil, stats == nil, slot.loadLb == nil {
            let plan = slot.prescription
            known = log.firstLoad(exercise, target: (plan.reps?.max, plan.rpe?.max), gym: gym, on: date)
            if known != nil { first = WorkoutLog.firstLoadReason }
        }
        let planned = slot.load(from: known)
        loadLb = slot.loadPct == 0 ? planned : planned.map { Loads.snap($0, loadingType: exercise.loadingType) }
        because = slot.loadLb == nil && slot.loadPct == 0 && stats?.nextLoadLb != nil ? stats?.because : first
        // Weeks away: the first load back is lighter, and says why.
        guard let base = loadLb, let last = stats?.lastPerformedAt else { return }
        let back = SessionStart.afterLayoff(
            base, dates: (LocalDate.string(for: last), LocalDate.string(for: date)),
            kit: InSession.Kit(exercise.loadingType, gym, assisted: exercise.tracking == .assistedReps))
        guard back.because != nil else { return }
        loadLb = back.loadLb
        because = back.because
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
