import Contracts
import Foundation
import SwiftData
import Training

/// A main lift's goal as the Goals screen offers it: Topset's suggestion from
/// the lift's pace, where the lift starts, and the goal already set, if any.
public struct GoalSuggestion: Hashable, Sendable, Identifiable {
    public var exerciseID: String
    public var name: String
    /// The lift's best when the block starts, as a set at the goal's reps; nil with no sets logged yet.
    public var start: GoalSet?
    public var suggested: GoalSet
    /// The lift's own pace, pounds of e1RM a week.
    public var lbPerWeek: Double?
    /// The block's training weeks, lighter weeks left out.
    public var weeks: Int
    public var startMaxLb: Double?
    public var stepLb: Double
    /// The goal already set for this block.
    public var goalID: String?
    public var current: GoalSet?

    public var id: String { exerciseID }

    /// Pounds of e1RM a week a goal needs from the block's start; nil before the lift has a set.
    public func neededPerWeek(_ goal: GoalSet) -> Double? {
        startMaxLb.map { (goal.e1rm - $0) / Double(max(1, weeks)) }
    }
}

extension CheckInBuilder {
    /// A goal's line on the check-in, and what the highlights read from it.
    struct GoalRead {
        var line: WeeklyCheckIn.GoalLine
        var input: CheckInInput.Goal?
    }

    /// Block goals hold at most this many lifts: the main ones.
    public static let mainLiftCount = 4

    /// A program's block goals that are not removed, in the order they were set.
    public static func goalQuery(_ programID: String) -> FetchDescriptor<LifterGoal> {
        let kind = LifterGoalRecord.Target.liftSet
        let removed = LifterGoalRecord.Status.removed.rawValue
        let id: String? = programID
        return FetchDescriptor<LifterGoal>(
            predicate: #Predicate { $0.kind == kind && $0.programID == id && $0.statusRaw != removed },
            sortBy: [SortDescriptor(\.createdAt)])
    }

    public func goals(of programID: String) -> [LifterGoal] {
        Diagnostics.attempt { try context.fetch(Self.goalQuery(programID)) } ?? []
    }

    /// Each main lift's suggested goal: the compound lifts the plan loads, first four in day order.
    public func goalSuggestions(for program: Program, at date: Date = .now) -> [GoalSuggestion] {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return [] }
        let lifts = Self.mainLifts(plan)
        let histories = BlockReviewer(context: context).histories(of: Set(lifts.map(\.id)), before: date)
        let blockStart = LocalDate.string(for: schedule.firstDate(week: 1))
        let experience = BlockReviewer(context: context).lifter()?.experience ?? .intermediate
        let weeks = max(1, plan.weeks - (plan.deload?.weeks.filter { $0 <= plan.weeks }.count ?? 0))
        let set = Dictionary(goals(of: program.id).compactMap { goal in goal.exerciseID.map { ($0, goal) } }) {
            first, _ in
            first
        }
        return lifts.map { lift in
            let read = LiftRead(lift.exercise, history: histories[lift.id] ?? [], blockStart: blockStart)
            let pace = Pace.of(read.points, experience: experience, mechanic: lift.exercise.mechanic)
            let step = Loads.step(for: lift.exercise.loadingType)
            let start = read.startMax
            let suggested =
                start.map {
                    BlockGoals.suggest(
                        .init(startMaxLb: $0, lbPerWeek: pace.lbPerWeek, weeks: weeks, reps: lift.reps, stepLb: step))
                } ?? GoalSet(loadLb: 0, reps: lift.reps)
            let goal = set[lift.id]
            return GoalSuggestion(
                exerciseID: lift.id, name: lift.exercise.name,
                start: start.map { BlockGoals.setAt($0, reps: lift.reps, stepLb: step) }, suggested: suggested,
                lbPerWeek: pace.lbPerWeek, weeks: weeks, startMaxLb: start, stepLb: step, goalID: goal?.id,
                current: goal.flatMap { goal in goal.reps.map { GoalSet(loadLb: goal.loadLb, reps: $0) } })
        }
    }

    /// The plan's main lifts: compound lifts counted in weight and reps, each once, at most four.
    public static func mainLifts(_ plan: ProgramSpec) -> [(id: String, exercise: CatalogExercise, reps: Int)] {
        var seen = Set<String>()
        var lifts: [(id: String, exercise: CatalogExercise, reps: Int)] = []
        for slot in plan.days.flatMap(\.prescriptions) where !seen.contains(slot.exerciseID) {
            guard let exercise = Catalog.exercise(slot.exerciseID), exercise.mechanic == .compound,
                exercise.tracking == .weightReps, exercise.loadingType != .bodyweight
            else { continue }
            seen.insert(slot.exerciseID)
            let reps = Int(slot.reps?.min ?? 5)
            lifts.append((slot.exerciseID, exercise, min(BlockGoals.maxGoalReps, max(1, reps))))
            if lifts.count == mainLiftCount { break }
        }
        return lifts
    }

    /// Each lift with a goal, or each main lift when none has one: the set it could do as the
    /// program started and now, at the same reps. A lift with no sets yet is left out.
    func results(_ read: WeekRead, goals: [WeeklyCheckIn.GoalLine]) -> [WeeklyCheckIn.LiftResult] {
        let lifts =
            goals.isEmpty
            ? Self.mainLifts(read.plan).map { (id: $0.id, reps: $0.reps, goal: BlockGoalProgress?.none) }
            : goals.map { (id: $0.exerciseID, reps: $0.goal.reps, goal: $0.progress) }
        return lifts.compactMap { lift in
            guard let exercise = Catalog.exercise(lift.id) else { return nil }
            let sessions = LiftRead(exercise, history: read.histories[lift.id] ?? [], blockStart: read.blockStart)
            guard let start = sessions.startMax, let now = sessions.best(through: nil) else { return nil }
            let step = Loads.step(for: exercise.loadingType)
            return WeeklyCheckIn.LiftResult(
                exerciseID: lift.id, name: exercise.name,
                start: BlockGoals.setAt(start, reps: lift.reps, stepLb: step),
                now: BlockGoals.setAt(now, reps: lift.reps, stepLb: step), goal: lift.goal)
        }
    }

    /// Every goal's line for the week, with how it was going the week before.
    func goalLines(_ read: WeekRead) -> [GoalRead] {
        let experience = BlockReviewer(context: context).lifter()?.experience ?? .intermediate
        let weekStart = LocalDate.string(for: read.schedule.firstDate(week: read.week))
        return goals(of: read.program.id).compactMap { goal in
            guard let id = goal.exerciseID, let reps = goal.reps, let exercise = Catalog.exercise(id) else {
                return nil
            }
            let target = GoalSet(loadLb: goal.loadLb, reps: reps)
            let stats = ExerciseStatsQuery.stats(for: id, in: context)
            let next = stats.flatMap { stats in
                stats.nextLoadLb.map { GoalSet(loadLb: $0, reps: Int(stats.nextRepsMin ?? Double(reps))) }
            }
            var line = WeeklyCheckIn.GoalLine(
                goalID: goal.id, exerciseID: id, name: exercise.name, goal: target, progress: nil, next: next)
            let lift = LiftRead(exercise, history: read.histories[id] ?? [], blockStart: read.blockStart)
            guard let start = lift.startMax else { return GoalRead(line: line, input: nil) }
            let pace = Pace.of(lift.points, experience: experience, mechanic: exercise.mechanic)
            let stalled = stats?.stalledAt.map { $0 < read.end } ?? false
            func progress(done: Int, through: String?) -> BlockGoalProgress {
                BlockGoals.progress(
                    .init(
                        goal: target, startMaxLb: start, nowMaxLb: lift.best(through: through) ?? start,
                        weeksDone: done, weeks: read.trainingWeeks, lbPerWeek: pace.lbPerWeek, stalled: stalled,
                        stepLb: Loads.step(for: exercise.loadingType)))
            }
            let now = progress(done: read.weeksDone, through: nil)
            line.progress = now
            let before = read.weeksDone > 1 ? progress(done: read.weeksDone - 1, through: weekStart) : nil
            let behind = now.status == .behind ? (before?.status == .behind ? 2 : 1) : 0
            return GoalRead(
                line: line,
                input: .init(
                    exerciseId: id, goal: target, status: now.status, weeksBehind: now.weeksBehind,
                    behindCheckIns: behind, projected: now.projected))
        }
    }
}

/// One lift's sessions as goals read them: its best e1RM per session, newest first.
struct LiftRead {
    /// How many sessions before a block's start its starting best reads.
    static let startSessions = 4

    let points: [PacePoint]
    let blockStart: String

    init(_ exercise: CatalogExercise, history: [Exposure], blockStart: String) {
        self.blockStart = blockStart
        points = history.compactMap { exposure in
            let working = exposure.sets.filter { $0.type.isWork }
            return E1RM.best(working, tracking: exercise.tracking, loadingType: exercise.loadingType).map {
                PacePoint(localDate: exposure.localDate, e1rmLb: $0.e1rmLb)
            }
        }
    }

    /// The best of the last sessions before the block, else its first session; nil with none.
    var startMax: Double? {
        let before = points.filter { $0.localDate < blockStart }.prefix(Self.startSessions).map(\.e1rmLb).max()
        return before ?? points.last { $0.localDate >= blockStart }?.e1rmLb
    }

    /// The best since the block started, before `through` ("2026-12-14") when given; nil with none.
    func best(through: String?) -> Double? {
        points.filter { point in point.localDate >= blockStart && (through.map { point.localDate < $0 } ?? true) }
            .map(\.e1rmLb).max()
    }
}
