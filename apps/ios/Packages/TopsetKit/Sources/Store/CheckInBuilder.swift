import Contracts
import Foundation
import SwiftData
import Training

/// Builds the weekly check-in on any context, so Home can work it out off the
/// main actor: which check-in is due, every finished week of a program, and
/// one week's check-in from the plan, the block goals and the logged sets.
/// Reads only; changes go through `ProgramBook`.
public struct CheckInBuilder {
    /// Days a finished week's check-in waits on Today before it steps aside.
    public static let cardDays = 7
    /// The check-in highlights' keys the lifter has seen, per program.
    static func seenKey(_ programID: String) -> String { "checkIn.seen.\(programID)" }
    /// The weeks whose check-in the lifter opened, per program.
    static func openedKey(_ programID: String) -> String { "checkIn.opened.\(programID)" }
    /// When the lifter last opened a check-in, so Home can drop its card.
    public static let openedAtKey = "checkIn.openedAt"

    let context: ModelContext
    let defaults: UserDefaults

    public init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
    }

    /// The check-in Today offers now, worked out on a context of its own off the main actor.
    @concurrent
    public static func due(in container: ModelContainer, at date: Date) async -> WeeklyCheckIn? {
        CheckInBuilder(context: ModelContext(container)).due(at: date)
    }

    /// One week's check-in of a program, worked out off the main actor.
    @concurrent
    public static func build(in container: ModelContainer, programID: String, week: Int, at date: Date) async
        -> WeeklyCheckIn?
    {
        let builder = CheckInBuilder(context: ModelContext(container))
        guard let program = builder.program(programID) else { return nil }
        return builder.checkIn(for: program, week: week, at: date)
    }

    /// Every main lift's suggested goal for a program, worked out off the main actor.
    @concurrent
    public static func suggestions(in container: ModelContainer, programID: String, at date: Date) async
        -> [GoalSuggestion]
    {
        let builder = CheckInBuilder(context: ModelContext(container))
        guard let program = builder.program(programID) else { return [] }
        return builder.goalSuggestions(for: program, at: date)
    }

    func program(_ id: String) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// The check-in Today offers: in a block's last week, that week's, which
    /// holds the next block; otherwise last week's, until it is opened or a
    /// week has passed.
    public func due(at date: Date = .now, calendar: Calendar = .current) -> WeeklyCheckIn? {
        let reviewer = BlockReviewer(context: context)
        guard let program = reviewer.activeProgram(), let schedule = program.calendar,
            schedule.hasStarted(now: date), !schedule.isStopped(on: date)
        else { return nil }
        let week = schedule.week(of: date)
        if week == schedule.weeks, reviewer.offer(at: date, defaults: defaults, calendar: calendar) != nil {
            return checkIn(for: program, week: week, at: date, calendar: calendar)
        }
        let last = week - 1
        guard last >= 1, last <= schedule.weeks, !opened(program.id).contains(last) else { return nil }
        return checkIn(for: program, week: last, at: date, calendar: calendar)
    }

    /// The weeks with a check-in, newest first: every finished week, and the
    /// running week once it is the block's last.
    public func weeks(of program: Program, at date: Date = .now) -> [Int] {
        Self.weeks(of: program, at: date)
    }

    /// The weeks with a check-in, newest first, from the program's own dates:
    /// no fetch, so a screen can read it while it draws.
    public static func weeks(of program: Program, at date: Date = .now) -> [Int] {
        guard let schedule = program.calendar, schedule.hasStarted(now: date) else { return [] }
        let week = schedule.week(of: date)
        let finished = program.status == .active ? min(week - 1, schedule.weeks) : schedule.weeks
        let last = program.status == .active && week == schedule.weeks ? week : finished
        return last >= 1 ? Array((1...last).reversed()) : []
    }

    /// One week's check-in; nil for a program with no plan or a week outside it.
    public func checkIn(
        for program: Program, week: Int, at date: Date = .now, calendar: Calendar = .current
    ) -> WeeklyCheckIn? {
        guard let plan = program.current?.plan, let schedule = program.calendar, (1...schedule.weeks).contains(week)
        else { return nil }
        let reviewer = BlockReviewer(context: context)
        let first = schedule.firstDate(week: week)
        let last = schedule.lastDate(week: week)
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last)) ?? last
        let read = WeekRead(
            program: program, plan: plan, schedule: schedule, week: week, end: end,
            histories: reviewer.histories(of: Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID)), before: end))
        let goals = goalLines(read)
        let days = dayCounts(program, plan: plan, schedule: schedule, through: week)
        let saved = report(from: first, to: last)
        var checkIn = WeeklyCheckIn(
            programID: program.id, programName: program.name, block: reviewer.blockNumber(of: program), week: week,
            weeks: schedule.weeks, firstDay: first, lastDay: last, daysDone: days.done, daysPlanned: days.planned,
            hardSets: hardSets(from: first, to: end), ratingShift: nil, goals: goals.map(\.line),
            muscles: [], highlights: CheckInHighlights.of(CheckInInput()),
            nextBlock: week == schedule.weeks ? reviewer.checkIn(for: program, at: date, calendar: calendar) : nil,
            reportID: saved?.id, reportHeadline: saved?.headline)
        let slots = reviewSlots(read, reviewer: reviewer)
        checkIn.muscles = muscleLines(read, slots: slots, reviewer: reviewer)
        let shifts = slots.compactMap { CheckInSignals.ratingShift($0, since: LocalDate.string(for: first)) }
        checkIn.ratingShift = shifts.isEmpty ? nil : shifts.reduce(0, +) / Double(shifts.count)
        var input = CheckInInput()
        input.goals = goals.compactMap(\.input)
        input.muscles = checkIn.muscles.map { .init(group: $0.group, sets: $0.sets, answer: $0.answer) }
        input.ratingShifts = shifts
        input.daysDone = days.done
        input.daysPlanned = days.planned
        input.shortWeeks = days.shortInARow
        input.weeksLeft = read.trainingWeeks - read.weeksDone
        input.seen = defaults.stringArray(forKey: Self.seenKey(program.id)) ?? []
        addLiftNews(to: &input, ids: Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID)), from: first, to: end)
        checkIn.highlights = CheckInHighlights.of(input)
        return checkIn
    }

    /// The weeks of this program whose check-in was opened.
    func opened(_ programID: String) -> Set<Int> {
        Set((defaults.array(forKey: Self.openedKey(programID)) as? [Int]) ?? [])
    }

    /// Days trained against days planned this week, and weeks in a row up to it
    /// that ran short. Every lifting workout counts, on the program or not, as
    /// new bests do.
    private func dayCounts(
        _ program: Program, plan: ProgramSpec, schedule: ProgramCalendar, through week: Int
    ) -> (done: Int, planned: Int, shortInARow: Int) {
        let planned = plan.days.count
        let start = schedule.firstDate(week: 1)
        let end = schedule.firstDate(week: week + 1)
        let workouts = ((try? context.fetch(WorkoutQuery.completed(in: DateInterval(start: start, end: end)))) ?? [])
            .filter { workout in workout.exercises.contains { !Self.isRunOrWalk($0.exerciseID) } }
        var done: [Int: Int] = [:]
        for workout in workouts { done[schedule.week(of: workout.startedAt), default: 0] += 1 }
        var short = 0
        while week - short >= 1, (done[week - short] ?? 0) < planned { short += 1 }
        return (min(done[week] ?? 0, planned), planned, short)
    }

    private static func isRunOrWalk(_ exerciseID: String) -> Bool {
        RunExercises.isRun(exerciseID) || RunExercises.isWalk(exerciseID)
    }

    /// Hard sets logged between two dates, on the program or not: a set rated RPE 7 or harder, or unrated.
    private func hardSets(from start: Date, to end: Date) -> Double {
        let window = DateInterval(start: start, end: max(start, end))
        return ((try? context.fetch(WorkoutQuery.sets(in: window))) ?? [])
            .filter { set in
                set.isLogged && set.exercise?.workout?.status == .completed
                    && !Self.isRunOrWalk(set.exercise?.exerciseID ?? "")
            }
            .reduce(0) { $0 + SetMath.hardSetCredit($1.input) }
    }

    /// The AI's saved check-in for these days, when it wrote one.
    private func report(from first: Date, to last: Date) -> (id: String, headline: String)? {
        let from = LocalDate.string(for: first)
        let to = LocalDate.string(for: last)
        let weekly = SavedReport.Kind.weekly.rawValue
        var descriptor = FetchDescriptor<SavedReport>(
            predicate: #Predicate { $0.kindRaw == weekly && $0.periodFrom >= from && $0.periodFrom <= to },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor).first).map { ($0.id, $0.headline) }
    }
}

/// What one week's check-in reads once: the plan, its calendar and each lift's sessions up to the week's end.
struct WeekRead {
    let program: Program
    let plan: ProgramSpec
    let schedule: ProgramCalendar
    let week: Int
    /// The day after the week's last day.
    let end: Date
    /// Each lift's sessions before `end`, newest first.
    let histories: [String: [Exposure]]

    /// The block's first day, "2026-11-23".
    var blockStart: String { LocalDate.string(for: schedule.firstDate(week: 1)) }

    /// Weeks in the block that are not lighter ones.
    var trainingWeeks: Int {
        max(1, plan.weeks - (plan.deload?.weeks.filter { $0 <= plan.weeks }.count ?? 0))
    }

    /// Training weeks done by the end of this one.
    var weeksDone: Int {
        (1...week).count { !(plan.deload?.weeks.contains($0) ?? false) }
    }
}
