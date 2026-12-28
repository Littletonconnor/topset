import Contracts
import Foundation
import SwiftData
import Training

/// A compound lift the plan loads, at the reps its goal is set at.
public struct MainLift: Sendable {
    public var exercise: CatalogExercise
    public var reps: Int

    public var id: String { exercise.id }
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
        (Diagnostics.attempt { try context.fetch(Self.goalQuery(programID)) } ?? []).onePerLift()
    }

    /// The plan's main lifts, in day order: at most four.
    public static func mainLifts(_ plan: ProgramSpec) -> [MainLift] {
        Array(allMainLifts(plan).prefix(mainLiftCount))
    }

    /// Every compound lift in the plan counted in weight and reps, each once.
    static func allMainLifts(_ plan: ProgramSpec) -> [MainLift] {
        var seen = Set<String>()
        return plan.days.flatMap(\.prescriptions).compactMap { slot in
            guard let exercise = Catalog.exercise(slot.exerciseID), exercise.mechanic == .compound,
                exercise.tracking == .weightReps, exercise.loadingType != .bodyweight,
                seen.insert(slot.exerciseID).inserted
            else { return nil }
            let reps = Int(slot.reps?.min ?? 5)
            return MainLift(exercise: exercise, reps: min(BlockGoals.maxGoalReps, max(1, reps)))
        }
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
        let planned = Set(read.plan.days.flatMap(\.prescriptions).map(\.exerciseID))
        return goals(of: read.program.id).compactMap { goal in
            // A lift swapped out of the plan takes its goal with it.
            guard let id = goal.exerciseID, planned.contains(id), let reps = goal.reps,
                let exercise = Catalog.exercise(id)
            else {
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
            if now.status == .reached { line.hitOn = lift.firstDay(reaching: target) }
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

    /// The first day since the block started that was worth this set; nil when it was already there at the start.
    func firstDay(reaching goal: GoalSet) -> Date? {
        points.last { $0.localDate >= blockStart && $0.e1rmLb >= goal.e1rm }.flatMap {
            LocalDate.date(from: $0.localDate)
        }
    }
}
