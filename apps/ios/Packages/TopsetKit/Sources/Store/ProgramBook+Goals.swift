import Contracts
import Foundation
import SwiftData
import Training

/// Block goals and what a weekly check-in can change: set or move a goal,
/// mark a check-in read, change a muscle's sets from next week, take a lighter
/// week, or add a week to the block. Every change to the plan writes a version
/// the change log can undo.
extension ProgramBook {
    /// Sets or moves the block's goal on one lift: a set by the end of its last full week.
    @discardableResult
    public func setGoal(
        _ set: GoalSet, exerciseID: String, for program: Program, at date: Date = .now
    ) -> LifterGoal? {
        guard let schedule = program.calendar else { return nil }
        let last = program.current?.plan.lastFullWeek ?? schedule.weeks
        let by = LocalDate.string(for: schedule.lastDate(week: last))
        let existing = CheckInBuilder(context: context).goals(of: program.id).first { $0.exerciseID == exerciseID }
        let goal: LifterGoal
        if let existing {
            existing.loadLb = set.loadLb
            existing.reps = set.reps
            existing.by = by
            existing.status = .active
            goal = existing
        } else {
            goal = LifterGoal(
                target: LifterGoalRecord.Target(
                    kind: LifterGoalRecord.Target.liftSet, exerciseID: exerciseID, loadLb: set.loadLb, reps: set.reps,
                    programID: program.id),
                by: by, at: date)
            context.insert(goal)
        }
        Outbox.enqueue(.putGoal, recordID: goal.id, in: context, at: date)
        save()
        return goal
    }

    /// Sets every suggestion as the block's goal, keeping any already set.
    public func useGoals(_ suggestions: [GoalSuggestion], for program: Program, at date: Date = .now) {
        for suggestion in suggestions where suggestion.current == nil && suggestion.start != nil {
            setGoal(suggestion.suggested, exerciseID: suggestion.exerciseID, for: program, at: date)
        }
        Diagnostics.note("block goals set", area: "programs", ["goals": .int(suggestions.count)])
    }

    /// The check-in was read: its card leaves Today and its top highlights stay quiet until they change.
    public func markRead(_ checkIn: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now) {
        let openedKey = CheckInBuilder.openedKey(checkIn.programID)
        var opened = (defaults.array(forKey: openedKey) as? [Int]) ?? []
        if !opened.contains(checkIn.week) { opened.append(checkIn.week) }
        defaults.set(opened, forKey: openedKey)
        let seenKey = CheckInBuilder.seenKey(checkIn.programID)
        let seen = Set(defaults.stringArray(forKey: seenKey) ?? []).union(checkIn.highlights.top.map(\.key))
        defaults.set(seen.sorted(), forKey: seenKey)
        defaults.set(date.timeIntervalSince1970, forKey: CheckInBuilder.openedAtKey)
    }

    /// A muscle's weekly sets from next week on, spread over its lifts.
    /// Returns the change-log line that undoes it, or nil when nothing changed.
    @discardableResult
    public func changeSets(
        _ group: MuscleGroup, by change: Int, in program: Program, at date: Date = .now
    ) -> ChangeEntry? {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        let reviewer = BlockReviewer(context: context)
        let chain = reviewer.sameName(as: program)
        let slots = plan.days.flatMap { day in
            day.prescriptions.compactMap { reviewer.reviewSlot($0, day: day, chain: chain, history: []) }
        }
        let edits = CheckInSignals.edits(slots, group: group, change: change).map(BlockCheckIn.op)
        let week = min(schedule.weeks, schedule.currentWeek(now: date) + 1)
        guard let edited = Diagnostics.attempt({ try plan.applying(edits) }), edited != plan,
            let version = save(edited, to: program, fromWeek: week, at: date)
        else { return nil }
        Diagnostics.note("check-in sets changed", area: "programs", ["sets": .int(change)])
        return entry(creating: version, of: program)
    }

    /// Next week lighter, from a check-in: half the sets, 10% lighter.
    @discardableResult
    public func lighterWeek(in program: Program, at date: Date = .now) -> [SessionOverride] {
        guard let schedule = program.calendar else { return [] }
        let week = schedule.currentWeek(now: date) + 1
        guard week <= schedule.weeks else { return [] }
        return takeDeload(EarlyDeload(exerciseIDs: [], names: [], programID: program.id, week: week), at: date)
    }

    /// One more week in the block, after two short ones; a lighter last week stays last.
    @discardableResult
    public func addWeek(to program: Program, at date: Date = .now) -> ChangeEntry? {
        guard let plan = program.current?.plan else { return nil }
        var ops: [ChangeOp] = [.setWeeks(plan.weeks + 1)]
        if let deload = plan.deload, deload.weeks.contains(plan.weeks) {
            let weeks = deload.weeks.map { $0 == plan.weeks ? plan.weeks + 1 : $0 }
            ops.append(.setDeload(PlanDeload(weeks: weeks, setsDelta: deload.setsDelta, loadPct: deload.loadPct)))
        }
        guard let edited = Diagnostics.attempt({ try plan.applying(ops) }),
            let version = save(edited, to: program, at: date)
        else {
            return nil
        }
        Diagnostics.note("check-in week added", area: "programs")
        return entry(creating: version, of: program)
    }
}

extension ProgramSpec {
    /// The block's last week that isn't a deload: when its goals are due,
    /// since a deload's weights are lighter on purpose.
    public var lastFullWeek: Int {
        (1...max(1, weeks)).last { deload?.weeks.contains($0) != true } ?? weeks
    }
}
