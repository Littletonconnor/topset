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
    /// Two sets of each lift, coming back after time away.
    public var isEasy: Bool
    /// The program's planned deload, when the week is one.
    public var planned: PlanDeload?
    /// Where each lift that joined from a missed day came from, by slot key.
    public var joined: [String: ProgramDay.Source]
    /// Why a lift opens heavier than its own last time, by slot key: "From your Overhead Press, 115 × 7".
    public var fromHarder: [String: String]
    /// The weighted lifts never logged that open with no weight, by slot key: the lifter picks the first one.
    public var firstTime: Set<String>

    public init(
        day: ProgramDay, isDeload: Bool = false, isEasy: Bool = false, planned: PlanDeload? = nil,
        joined: [String: ProgramDay.Source] = [:], fromHarder: [String: String] = [:],
        firstTime: Set<String> = []
    ) {
        self.day = day
        self.isDeload = isDeload
        self.isEasy = isEasy
        self.planned = planned
        self.joined = joined
        self.fromHarder = fromHarder
        self.firstTime = firstTime
    }
}

extension ProgramBook {
    /// The same book, for opening several days or weeks at one moment: what
    /// their first loads share is read once.
    public func readingOnce() -> ProgramBook {
        var book = self
        book.firstReads = FirstLoadReads()
        return book
    }

    /// The same book without the changes made for one week only: what the plan had before them.
    public func beforeChanges() -> ProgramBook {
        var book = self
        book.leavesOutChanges = true
        return book
    }

    /// One day as its workout would open in the week `date` falls in.
    /// - Parameter allSets: in an easy week, the lifter wants the whole workout, not two sets of each lift.
    public func opening(
        _ day: ProgramDay, in program: Program, on date: Date = .now, allSets: Bool = false
    ) -> OpeningDay {
        let week = max(1, program.calendar?.week(of: date) ?? 1)
        let plan = sessionPlan(day, in: program, week: week, allSets: allSets)
        return open([(day, plan)], deload: deload(in: program, week: week), at: .now)[day.dayKey]
            ?? OpeningDay(day: day)
    }

    /// One day as its workout would open for a lifter back from a break, until it picks the program up.
    public func opening(
        _ day: ProgramDay, in program: Program, backFrom layoff: Layoff, allSets: Bool = false
    ) -> OpeningDay {
        let plan = self.plan(day, backFrom: layoff, in: program, allSets: allSets)
        return open([(day, plan)], deload: nil, at: .now)[day.dayKey] ?? OpeningDay(day: day)
    }

    /// The planned deload in force in a week; an easy week has none.
    private func deload(in program: Program, week: Int) -> PlanDeload? {
        guard let deload = program.current?.plan.deload, deload.weeks.contains(week),
            program.calendar?.isEasy(week: week) != true
        else { return nil }
        return deload
    }

    /// Days of one week as their workouts would open, by day key: the same
    /// sets and loads `WorkoutLog.start` fills in, from one fetch of the lifts' stats.
    public func opening(_ days: [ProgramDay], in program: Program, week: Int, at now: Date = .now)
        -> [String: OpeningDay]
    {
        open(
            days.map { ($0, sessionPlan($0, in: program, week: week)) }, deload: deload(in: program, week: week),
            at: now)
    }

    private func open(_ plans: [(ProgramDay, SessionPlan)], deload: PlanDeload?, at now: Date) -> [String: OpeningDay] {
        let lifts = Set(plans.flatMap { $0.1.slots.map(\.prescription.exerciseID) })
        let stats = ExerciseStatsQuery.stats(for: lifts, in: context)
        let gym = Profile(context: context).gym
        let log = WorkoutLog(context: context).readingOnce(firstReads ?? FirstLoadReads())
        return Dictionary(
            plans.map { day, plan in
                var opened = day
                var fromHarder: [String: String] = [:]
                var firstTime: Set<String> = []
                opened.prescriptions = plan.slots.map { slot in
                    var shown = slot.prescription
                    guard let exercise = Catalog.exercise(shown.exerciseID) else { return shown }
                    let known = stats[shown.exerciseID]
                    let load = OpeningLoad(slot, exercise: exercise, stats: known, gym: gym, on: now, log: log)
                    fromHarder[shown.slotKey] = load.fromHarder
                    if known == nil, load.loadLb == nil, !load.findsMax, exercise.tracking == .weightReps {
                        firstTime.insert(shown.slotKey)
                    }
                    if !load.sets.isEmpty { shown.bySet = load.sets.map(SetDose.init) }
                    shown.target = shown.target.opening(at: load.loadLb, measure: known?.nextMeasure)
                    return shown
                }
                let joined = plan.slots.compactMap { slot in slot.from.map { (slot.prescription.slotKey, $0) } }
                return (
                    day.dayKey,
                    OpeningDay(
                        day: opened, isDeload: plan.deload, isEasy: plan.isEasy, planned: deload,
                        joined: Dictionary(joined) { first, _ in first }, fromHarder: fromHarder,
                        firstTime: firstTime)
                )
            },
            uniquingKeysWith: { first, _ in first })
    }
}
