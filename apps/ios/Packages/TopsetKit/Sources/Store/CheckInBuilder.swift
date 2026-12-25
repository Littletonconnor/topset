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
    /// The weeks whose check-in the lifter opened, per program.
    static func openedKey(_ programID: String) -> String { "checkIn.opened.\(programID)" }
    /// Whether the lifter took a week's suggestion or put it away, so it neither runs twice nor asks again.
    static func answeredKey(_ programID: String, week: Int) -> String { "checkIn.answered.\(programID).\(week)" }

    public static func setAnswered(_ answered: Bool, on checkIn: WeeklyCheckIn, defaults: UserDefaults = .standard) {
        setAnswered(answered, programID: checkIn.programID, week: checkIn.week, defaults: defaults)
    }

    static func setAnswered(_ answered: Bool, programID: String, week: Int, defaults: UserDefaults) {
        defaults.set(answered, forKey: answeredKey(programID, week: week))
    }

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
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The week Today offers: in the program's last week, that week's, which
    /// asks what's next; otherwise last week's, until it is opened, or its
    /// coach's answer is answered, or a week has passed.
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
        // An easy week after a break has nothing to judge.
        guard last >= 1, last <= schedule.weeks, !schedule.isEasy(week: last) else { return nil }
        let isRead = opened(program.id).contains(last)
        guard !isRead || !defaults.bool(forKey: Self.answeredKey(program.id, week: last)) else { return nil }
        let review = checkIn(for: program, week: last, at: date, calendar: calendar)
        // The coach's answer waits for one of its own, however often the week is opened.
        return isRead && review?.advice == nil ? nil : review
    }

    /// The weeks with a check-in, newest first: every finished week, and the
    /// running week once it is the block's last.
    public func weeks(of program: Program, at date: Date = .now) -> [Int] {
        Self.weeks(of: program, at: date)
    }

    /// The finished weeks, newest first, up to where a stopped program stopped, from the program's own dates:
    /// no fetch, so a screen can read it while it draws.
    public static func weeks(of program: Program, at date: Date = .now) -> [Int] {
        guard let schedule = program.calendar, schedule.hasStarted(now: date) else { return [] }
        let last =
            program.status == .active
            ? min(schedule.week(of: date) - 1, schedule.weeks)
            : min(program.endedAt.map { schedule.week(of: $0) } ?? schedule.weeks, schedule.weeks)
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
        let days = dayCounts(plan: plan, schedule: schedule, through: week)
        let saved = report(from: first, to: last)
        var checkIn = WeeklyCheckIn(
            programID: program.id, programName: program.name, week: week, weeks: schedule.weeks, firstDay: first,
            lastDay: last, daysDone: days.done, daysPlanned: days.planned,
            goals: goals.map(\.line), muscles: [], reportID: saved?.id, reportHeadline: saved?.headline)
        if week == schedule.weeks, date < end {
            checkIn.nextBlock = reviewer.checkIn(for: program, at: date, calendar: calendar)
            checkIn.results = results(read, goals: checkIn.goals)
        }
        let slots = reviewSlots(read, reviewer: reviewer)
        checkIn.muscles = muscleLines(read, slots: slots, reviewer: reviewer)
        // A change starts next week, so only the week just finished has one to suggest, and the
        // last week holds its changes for what's next.
        guard program.status == .active, week + 1 < schedule.weeks, schedule.week(of: date) == week + 1,
            !defaults.bool(forKey: Self.answeredKey(program.id, week: week))
        else { return checkIn }
        var input = CheckInInput()
        input.goals = goals.compactMap(\.input)
        input.muscles = checkIn.muscles.map { .init(group: $0.group, sets: $0.sets, answer: $0.answer) }
        input.ratingShifts = slots.compactMap {
            CheckInSignals.ratingShift($0, since: LocalDate.string(for: first))
        }
        input.daysDone = days.done
        input.daysPlanned = days.planned
        input.shortWeeks = days.shortInARow
        input.weeksLeft = read.trainingWeeks - read.weeksDone
        checkIn.advice = advice(read, slots: slots, signals: input, at: date)
        // One thing to change a week. More sets come only from the coach's read, once effort, rest and food are fine.
        if checkIn.advice == nil {
            checkIn.suggestion = CheckInHighlights.of(input).all.first { $0.action != nil && $0.kind != .muscleAdd }
        }
        return checkIn
    }

    /// The weeks of this program whose check-in was opened.
    func opened(_ programID: String) -> Set<Int> {
        Set((defaults.array(forKey: Self.openedKey(programID)) as? [Int]) ?? [])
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
        return (Diagnostics.attempt { try context.fetch(descriptor) }?.first).map { ($0.id, $0.headline) }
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

    /// The week's last day.
    var lastDay: Date { schedule.lastDate(week: week) }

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
