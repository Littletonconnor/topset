import Contracts
import Foundation
import SwiftData
import Training

/// A lift as the next workout that has it opens: its load, the program's reps, and why.
public struct NextOpening: Equatable, Sendable {
    public var loadLb: Double?
    public var reps: Bounds?
    /// Empty when this week's change sets the load, which the rule's reason doesn't explain.
    public var because: String

    /// The program names it as a percent of the lifter's max.
    public var isPercent: Bool

    public init(loadLb: Double?, reps: Bounds?, because: String, isPercent: Bool = false) {
        self.isPercent = isPercent
        self.loadLb = loadLb
        self.reps = reps
        self.because = because
    }
}

extension ProgramBook {
    /// How the running program has this lift opening next, the same numbers
    /// Today and the workout show; nil with no program, or when no day ahead has the lift.
    public func nextOpening(of exerciseID: String, at now: Date = .now) -> NextOpening? {
        guard let program = activeProgram(), let exercise = Catalog.exercise(exerciseID),
            let (day, week) = nextDay(with: exerciseID, in: program, at: now),
            let slot = sessionPlan(day, in: program, week: week).slots
                .first(where: { $0.prescription.exerciseID == exerciseID })
        else { return nil }
        let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context)
        let load = OpeningLoad(
            slot, exercise: exercise, stats: stats,
            gym: Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym,
            on: now, log: WorkoutLog(context: context, defaults: defaults))
        let deload = program.current?.plan.deload.flatMap { $0.weeks.contains(week) ? $0 : nil }
        // A lift with no load still says why its reps are next; the week's own load change isn't the rule's.
        let rule = slot.loadLb == nil && slot.loadPct == 0 ? stats?.because : nil
        return NextOpening(
            loadLb: load.loadLb, reps: slot.prescription.reps.map { Bounds(min: $0.min, max: $0.max) },
            because: load.because ?? deload.map { WorkoutLog.deloadReason($0) } ?? rule ?? "",
            isPercent: load.percent != nil)
    }

    /// The next day still to do that has the lift, and its week. A day missed
    /// earlier this week comes before next week's.
    private func nextDay(with exerciseID: String, in program: Program, at now: Date) -> (ProgramDay, week: Int)? {
        guard let running = running(program, now: now) else { return nil }
        func hasLift(_ day: ProgramDay) -> Bool {
            day.prescriptions.contains { $0.exerciseID == exerciseID }
                || maxDayAdds(exerciseID, to: day, in: program, at: now)
        }
        let calendar = running.calendar
        let week = calendar.week(of: now)
        let ahead = calendar.upNext(running.days.filter(hasLift), log: running.log, from: now)
            .map { ($0.day, week: calendar.week(of: $0.date)) }
        if let ahead, ahead.week == week { return ahead }
        let missed = calendar.hasStarted(now: now) ? running.toDo(week: week).first(where: hasLift) : nil
        return missed.map { ($0, week: week) } ?? ahead
    }
}
