import Contracts
import Foundation
import SwiftData
import Training

/// A running program's goals as they stand today, and the ones Topset sets.
extension CheckInBuilder {
    /// The goals of a program, worked out off the main actor.
    @concurrent
    public static func goals(in container: ModelContainer, programID: String, at date: Date) async -> ProgramGoals? {
        let builder = CheckInBuilder(context: ModelContext(container))
        return builder.program(programID).flatMap { builder.programGoals($0, at: date) }
    }

    /// Each main lift with its goal, how it is going and the goals to pick from. Nil for a program with no plan.
    public func programGoals(_ program: Program, at date: Date = .now) -> ProgramGoals? {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        let reviewer = BlockReviewer(context: context)
        let set = goals(of: program.id)
        let lifts = Self.goalLifts(plan, goals: set)
        let finished = max(0, min(schedule.weeks, schedule.week(of: date) - 1))
        let isLighter = { (week: Int) in plan.deload?.weeks.contains(week) == true }
        let read = GoalsRead(
            histories: reviewer.histories(of: Set(lifts.map(\.id)), before: date),
            blockStart: LocalDate.string(for: schedule.firstDate(week: 1)),
            experience: reviewer.lifter()?.experience ?? .intermediate,
            weeks: max(1, (1...schedule.weeks).count { !isLighter($0) }),
            weeksDone: finished == 0 ? 0 : (1...finished).count { !isLighter($0) })
        let by = schedule.lastDate(week: plan.lastFullWeek)
        return ProgramGoals(
            goals: lifts.map { lift in goal(lift, set: set.first { $0.exerciseID == lift.id }, read, at: date) },
            by: by, weeksDone: read.weeksDone, isPast: LocalDate.string(for: date) > LocalDate.string(for: by))
    }

    /// The lifts goals are about: at most four, the ones that already have a goal first, in day order.
    static func goalLifts(_ plan: ProgramSpec, goals: [LifterGoal]) -> [MainLift] {
        let set = Set(goals.compactMap(\.exerciseID))
        let all = allMainLifts(plan)
        let picked = Set(
            (all.filter { set.contains($0.id) } + all.filter { !set.contains($0.id) }).prefix(mainLiftCount).map(\.id))
        return all.filter { picked.contains($0.id) }
    }

    /// What every lift's goal reads once.
    private struct GoalsRead {
        let histories: [String: [Exposure]]
        let blockStart: String
        let experience: Experience
        let weeks: Int
        let weeksDone: Int
    }

    private func goal(_ lift: MainLift, set: LifterGoal?, _ read: GoalsRead, at date: Date) -> ProgramGoal {
        let sessions = LiftRead(lift.exercise, history: read.histories[lift.id] ?? [], blockStart: read.blockStart)
        let current = set.flatMap { goal in goal.reps.map { GoalSet(loadLb: goal.loadLb, reps: $0) } }
        var result = ProgramGoal(exerciseID: lift.id, name: lift.exercise.name, reps: lift.reps, current: current)
        guard let start = sessions.startMax else { return result }
        let pace = Pace.of(sessions.points, experience: read.experience, mechanic: lift.exercise.mechanic)
        let now = max(start, sessions.best(through: nil) ?? start)
        let step = Loads.step(for: lift.exercise.loadingType)
        func offer(from max: Double, weeks: Int) -> ProgramGoal.Offer {
            let input = BlockGoals.SuggestInput(
                startMaxLb: max, lbPerWeek: pace.lbPerWeek, weeks: weeks, reps: lift.reps, stepLb: step)
            let base = BlockGoals.setAt(max, reps: lift.reps, stepLb: step)
            let atPace = BlockGoals.setAt(
                max + Swift.max(0, pace.lbPerWeek ?? 0) * Double(weeks), reps: lift.reps, stepLb: step)
            return .init(
                start: base, choices: BlockGoals.choices(input), weeks: weeks, isOwnPace: atPace.loadLb > base.loadLb)
        }
        let first = offer(from: start, weeks: read.weeks)
        // Once the lift has done what it was offered, the next goals start from there.
        result.offer =
            now >= first.choices.challenging.e1rm
            ? offer(from: now, weeks: max(1, read.weeks - read.weeksDone)) : first
        guard let current else { return result }
        let stalled = ExerciseStatsQuery.stats(for: lift.id, in: context)?.stalledAt != nil
        let progress = BlockGoals.progress(
            .init(
                goal: current, startMaxLb: start, nowMaxLb: now, weeksDone: read.weeksDone, weeks: read.weeks,
                lbPerWeek: pace.lbPerWeek, stalled: stalled, stepLb: step))
        result.progress = progress
        result.status = read.weeksDone > 0 || progress.status == .reached ? progress.status : nil
        result.hitOn = progress.status == .reached ? sessions.firstDay(reaching: current) : nil
        return result
    }
}

extension ProgramBook {
    /// The running program still has a main lift with no goal, and time left to hit one.
    public func isMissingGoals(_ program: Program, at date: Date = .now) -> Bool {
        guard program.status == .active, let plan = program.current?.plan, let schedule = program.calendar,
            schedule.hasStarted(now: date),
            LocalDate.string(for: date) <= LocalDate.string(for: schedule.lastDate(week: plan.lastFullWeek))
        else { return false }
        let set = CheckInBuilder(context: context).goals(of: program.id)
        let lifts = CheckInBuilder.goalLifts(plan, goals: set)
        return lifts.contains { lift in !set.contains { $0.exerciseID == lift.id } }
    }

    /// Topset's goal for every main lift of the running program that has none, worked out off the main actor.
    /// A lift with no sets yet waits for its first.
    public func setMissingGoals(at date: Date = .now) async {
        guard let program = activeProgram(), isMissingGoals(program, at: date) else { return }
        let id = program.id
        guard let goals = await CheckInBuilder.goals(in: context.container, programID: id, at: date),
            let running = activeProgram(), running.id == id
        else { return }
        setMissing(goals, for: running, at: date)
    }

    /// Writes Topset's pick for each lift with sets and no goal. One the lifter set meanwhile stays as it is.
    func setMissing(_ goals: ProgramGoals, for program: Program, at date: Date) {
        guard isMissingGoals(program, at: date) else { return }
        let set = Set(CheckInBuilder(context: context).goals(of: program.id).compactMap(\.exerciseID))
        var count = 0
        for goal in goals.goals where !set.contains(goal.exerciseID) {
            guard let offer = goal.offer else { continue }
            setGoal(offer.choices.challenging, exerciseID: goal.exerciseID, for: program, at: date)
            count += 1
        }
        if count > 0 { Diagnostics.note("goals set", area: "programs", ["goals": .int(count)]) }
    }
}
