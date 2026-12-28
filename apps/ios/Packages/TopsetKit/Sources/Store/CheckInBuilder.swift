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

    func program(_ id: String) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The week Today offers, until it is opened: in the program's last week, that week's, which asks what's
    /// next; otherwise the newest week that is ready, for as long as it is the newest.
    public func due(at date: Date = .now, calendar: Calendar = .current) -> WeeklyCheckIn? {
        let reviewer = BlockReviewer(context: context)
        if let program = running(at: date), let schedule = program.calendar, schedule.week(of: date) == schedule.weeks {
            if reviewer.offer(at: date, defaults: defaults, calendar: calendar) != nil {
                return checkIn(for: program, week: schedule.weeks, at: date, calendar: calendar)
            }
            // What's next is answered: only new maxes for the next run are left to ask about.
            if reviewer.checkIn(for: program, at: date, calendar: calendar) != nil {
                guard newMaxes(at: date) != nil else { return nil }
                return checkIn(for: program, week: schedule.weeks, at: date, calendar: calendar)
            }
        }
        guard !isNewestOpened(at: date, calendar: calendar) else { return nil }
        return latest(at: date, calendar: calendar)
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
            histories: reviewer.histories(
                of: Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID)).union(trained(from: first, to: end)),
                before: end))
        let goals = goalLines(read)
        let days = dayCounts(plan: plan, schedule: schedule, through: week)
        let isLighter = { (week: Int) in plan.deload?.weeks.contains(week) == true }
        let saved = report(from: first, to: last)
        var checkIn = WeeklyCheckIn(
            programID: program.id, programName: program.name, week: week, weeks: schedule.weeks, firstDay: first,
            lastDay: last, daysDone: days.done, daysPlanned: days.planned,
            goals: goals.map(\.line), muscles: [], reportID: saved?.id, reportHeadline: saved?.headline)
        checkIn.gains = Self.gains(read.histories, from: first, goals: checkIn.goals.map(\.exerciseID))
        checkIn.isLighter = isLighter(week)
        checkIn.isNextLighter = week < schedule.weeks && isLighter(week + 1)
        checkIn.isLatest = program.status == .active && newestDone(of: program, at: date, calendar: calendar) == week
        checkIn.isNextUnderWay = date >= end
        if week == schedule.weeks, date < end {
            checkIn.total = .init(done: days.inAll, planned: days.planned * schedule.weeks)
            checkIn.nextBlock = reviewer.checkIn(for: program, at: date, calendar: calendar)
            checkIn.results = results(read, goals: checkIn.goals)
        }
        let slots = reviewSlots(read, reviewer: reviewer)
        checkIn.muscles = muscleLines(read, slots: slots, reviewer: reviewer)
        // A change starts next week, so only the newest finished week has one to suggest, and the
        // last two weeks hold the coach's changes for what's next. New maxes are asked in the last week too.
        guard checkIn.isLatest || checkIn.asksWhatsNext,
            !defaults.bool(forKey: Self.answeredKey(program.id, week: week))
        else { return checkIn }
        checkIn.change = newMaxes(at: date)
        guard checkIn.change == nil, week < schedule.weeks else { return checkIn }
        guard week + 1 < schedule.weeks else {
            if MaxDayRun.current(defaults, at: date) == nil {
                checkIn.change = change(after: read, at: date) ?? weightChange(at: date)
            }
            return checkIn
        }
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
        answer(&checkIn, read, from: (slots, input), at: date)
        return checkIn
    }

    /// Every exercise of the week's lifting workouts, on the program or not.
    private func trained(from first: Date, to end: Date) -> Set<String> {
        Set(lifted(in: DateInterval(start: first, end: max(first, end))).flatMap(\.exercises).map(\.exerciseID))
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
