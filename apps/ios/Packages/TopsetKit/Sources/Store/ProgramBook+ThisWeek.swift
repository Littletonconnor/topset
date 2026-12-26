import Contracts
import Foundation
import SwiftData
import Training

/// "This week only": one planned session changed for one week, without a new
/// version. The session applies it when it starts; Undo takes it away.
extension ProgramBook {
    /// Changes one day of the program for the current week. Returns nil when
    /// there are no changes or the program has not started.
    @discardableResult
    public func changeThisWeek(
        _ changes: [AdjustOp], day: ProgramDay, in program: Program, at date: Date = .now
    ) -> SessionOverride? {
        guard let calendar = program.calendar else { return nil }
        return change(changes, on: (day, calendar.week(of: date)), in: program, at: date)
    }

    /// The same for a week named, this one or one to come.
    func change(
        _ changes: [AdjustOp], on place: (day: ProgramDay, week: Int), in program: Program, at date: Date
    ) -> SessionOverride? {
        guard !changes.isEmpty, let calendar = program.calendar else { return nil }
        let (day, week) = place
        guard (1...calendar.weeks).contains(week) else { return nil }
        let override = SessionOverride(week: week, dayKey: day.dayKey, changes: changes, at: date)
        override.program = program
        context.insert(override)
        let entry = ChangeEntry(
            action: .overrideAdded, actorName: Actor.you.name, title: "You: \(day.name), week \(week) only",
            detail: Self.summary(of: changes, in: day, days: program.current?.plan.days ?? []), programID: program.id,
            at: date)
        entry.overrideID = override.id
        context.insert(entry)
        upload(program, at: date)
        save()
        applyToRunningWorkout(changes, program: program, week: week, dayKey: day.dayKey)
        return override
    }

    /// The day as it runs this week: a ramping program's sets and RPE, then its overrides.
    /// - Parameter allSets: the lifter wants the whole workout in an easy week.
    public func thisWeek(
        _ day: ProgramDay, in program: Program, at date: Date = .now, allSets: Bool = false
    ) -> SessionPlan {
        guard let week = program.calendar?.week(of: date) else { return SessionPlan(day: day, changes: []) }
        return sessionPlan(day, in: program, week: week, allSets: allSets)
    }

    /// The day as it runs in one week of the program.
    func sessionPlan(_ day: ProgramDay, in program: Program, week: Int, allSets: Bool = false) -> SessionPlan {
        if !program.resumes.isEmpty, program.calendar?.isEasy(week: week) == true {
            return easyPlan(day, in: program, week: week, allSets: allSets)
        }
        // A planned deload week runs lighter and shorter before the week's own changes.
        let deload = program.current?.plan.deload.flatMap { $0.weeks.contains(week) ? $0 : nil }
        let changes = leavesOutChanges ? [] : program.overrides(week: week, dayKey: day.dayKey).flatMap(\.changes)
        let sources = Set(
            changes.compactMap { change -> String? in
                guard case .addFromDay(let dayKey, _, _) = change else { return nil }
                return dayKey
            })
        let days = sources.isEmpty ? [] : program.current?.plan.days.filter { sources.contains($0.dayKey) } ?? []
        let plan = SessionPlan(
            day: ramped(day, in: program, week: week),
            changes: (deload.map(SessionPlan.deloadChanges) ?? []) + changes,
            // A ramping program's percents have their lighter week written in.
            deload: deload != nil, percentsWritten: program.current?.plan.ramp == true ? deload?.loadPct ?? 0 : 0,
            days: days.map { ramped($0, in: program, week: week) })
        return toMaxDay(plan, of: day, in: program, week: week)
    }

    /// The day as an easy week runs it: the week the program goes on with, at two sets of each lift. Neither the
    /// deload nor the ramp of the week it stands in for applies.
    /// - Parameter easy: the easy week, which has no changes of its own before it starts.
    func easyPlan(_ day: ProgramDay, in program: Program, week easy: Int, allSets: Bool) -> SessionPlan {
        let isOn = !leavesOutChanges && program.calendar?.isEasy(week: easy) == true
        let changes = isOn ? program.overrides(week: easy, dayKey: day.dayKey).flatMap(\.changes) : []
        let week = min(easy + 1, program.current?.plan.weeks ?? easy)
        let days = program.current?.plan.days.map { ramped($0, in: program, week: week) } ?? []
        var plan = SessionPlan(day: ramped(day, in: program, week: week), changes: changes, days: days)
        if !allSets { plan.ease() }
        return plan
    }

    /// The day as it opens for a lifter just back, before the program is picked up.
    func plan(_ day: ProgramDay, backFrom layoff: Layoff, in program: Program, allSets: Bool) -> SessionPlan {
        guard !layoff.isLighter else {
            return easyPlan(day, in: program, week: layoff.easyWeek, allSets: allSets)
        }
        var plan = sessionPlan(day, in: program, week: layoff.week)
        if !allSets { plan.ease() }
        return plan
    }

    /// The change-log line that added an override, for undoing it from the day.
    public func entry(adding override: SessionOverride) -> ChangeEntry? {
        let overrideID: String? = override.id
        let descriptor = FetchDescriptor<ChangeEntry>(
            predicate: #Predicate { $0.overrideID == overrideID },
            sortBy: [SortDescriptor(\.at, order: .reverse)])
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first { $0.isUndoable }
    }

    /// "Skipped Lateral Raise", "Back Squat: 2 sets fewer", joined.
    /// - Parameter days: the program's days, which name a lift added from another day.
    public static func summary(of changes: [AdjustOp], in day: ProgramDay, days: [ProgramDay] = []) -> String {
        let slots = day.prescriptions + days.flatMap(\.prescriptions)
        let names = Dictionary(slots.map { ($0.slotKey, Catalog.name($0.exerciseID)) }) { first, _ in first }
        return changes.map { describe($0, names: names) }.joined(separator: "; ")
    }

    private static func describe(_ change: AdjustOp, names: [String: String]) -> String {
        let name = change.slotKey.flatMap { names[$0] } ?? "Every exercise"
        switch change {
        case .scaleLoad(_, let pct):
            return pct > 0 ? "\(name): heavier weights" : "\(name): lighter weights"
        case .changeSets(_, let delta):
            let count = abs(delta)
            return "\(name): \(count) \(count == 1 ? "set" : "sets") \(delta > 0 ? "more" : "fewer")"
        case .setLoad(_, let loadLb):
            return "\(name): \(loadLabel(loadLb))"
        case .swapExercise(_, let exerciseID):
            return "\(name) → \(Catalog.name(exerciseID))"
        case .skipExercise:
            return "Skipped \(name)"
        case .addFromDay(_, _, let sets):
            return "Added \(name): \(sets) \(sets == 1 ? "set" : "sets")"
        case .skipDay:
            return "Rest day"
        case .moveDay(let to):
            let day = date(from: to)?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            return "Moved to \(day ?? to)"
        }
    }
}
