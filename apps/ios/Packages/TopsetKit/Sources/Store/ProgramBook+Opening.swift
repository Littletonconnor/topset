import Contracts
import Foundation
import SwiftData
import Training

/// A program day as its workout would open now.
public struct OpeningDay: Equatable, Sendable {
    /// The day with that week's sets, effort and changes, and each lift at the load it opens at.
    public var day: ProgramDay
    /// A lighter session: the program's deload week, or a day made lighter for the week.
    public var isDeload: Bool
    /// The program's planned deload, when the week is one.
    public var planned: PlanDeload?

    public init(day: ProgramDay, isDeload: Bool = false, planned: PlanDeload? = nil) {
        self.day = day
        self.isDeload = isDeload
        self.planned = planned
    }
}

extension ProgramBook {
    /// One day as its workout would open in the week `date` falls in.
    public func opening(_ day: ProgramDay, in program: Program, on date: Date = .now) -> OpeningDay {
        opening([day], in: program, week: max(1, program.calendar?.week(of: date) ?? 1))[day.dayKey]
            ?? OpeningDay(day: day)
    }

    /// Days of one week as their workouts would open, by day key: the same
    /// sets and loads `WorkoutLog.start` fills in, from one fetch of the lifts' stats.
    public func opening(_ days: [ProgramDay], in program: Program, week: Int, at now: Date = .now)
        -> [String: OpeningDay]
    {
        let deload = program.current?.plan.deload.flatMap { $0.weeks.contains(week) ? $0 : nil }
        let plans = days.map { ($0, sessionPlan($0, in: program, week: week)) }
        let lifts = Set(plans.flatMap { $0.1.slots.map(\.prescription.exerciseID) })
        let stats = ExerciseStatsQuery.stats(for: lifts, in: context)
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let log = WorkoutLog(context: context)
        return Dictionary(
            plans.map { day, plan in
                var opened = day
                opened.prescriptions = plan.slots.map { slot in
                    var shown = slot.prescription
                    guard let exercise = Catalog.exercise(shown.exerciseID) else { return shown }
                    let known = stats[shown.exerciseID]
                    let load = OpeningLoad(slot, exercise: exercise, stats: known, gym: gym, on: now, log: log)
                    shown.target = shown.target.opening(at: load.loadLb, measure: known?.nextMeasure)
                    return shown
                }
                return (day.dayKey, OpeningDay(day: opened, isDeload: plan.deload, planned: deload))
            },
            uniquingKeysWith: { first, _ in first })
    }
}

extension ProgramBook {
    /// The lighter load a lift opens at while the program is in a deload week
    /// and still has it to do, and why; nil in any other week, when the
    /// rule's next load is the one to show.
    public func deloadOpening(of exerciseID: String, at now: Date = .now) -> (loadLb: Double, because: String)? {
        guard let program = activeProgram(), let deload = program.current?.plan.deload,
            let calendar = program.calendar, calendar.hasStarted(now: now),
            deload.weeks.contains(calendar.week(of: now)), let running = running(program, now: now),
            let day = running.toDo(week: calendar.week(of: now)).first(where: { day in
                day.prescriptions.contains { $0.exerciseID == exerciseID }
            }),
            let load = opening(day, in: program, on: now).day.prescriptions
                .first(where: { $0.exerciseID == exerciseID })?.target.loadLb
        else { return nil }
        return (load, WorkoutLog.deloadReason(deload))
    }
}
