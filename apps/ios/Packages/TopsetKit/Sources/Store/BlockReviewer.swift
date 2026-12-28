import Contracts
import Foundation
import SwiftData
import Training

/// Works out the block check-in on any context, so Home can do it off the
/// main actor: whether one is due, and the block review in Training fed from
/// the program that is ending and the lifter's own logged sets. Reads only;
/// answering and starting the next block are `ProgramBook`'s.
public struct BlockReviewer {
    /// Blocks shorter than this end without a check-in.
    public static let checkInWeeks = 3
    /// Sessions read per lift: a long block's sessions and the stall lookback before it.
    static let reviewSessions = 30
    /// How far back those sessions are read: a long block and the stall lookback before it.
    static let historyDays = 26 * 7
    /// The next block starts only for a lifter who trained in the block's last this many days.
    static let activeDays = 14
    /// When the lifter last answered a check-in, so Home can drop its card.
    public static let answeredAtKey = "blockCheckIn.answeredAt"

    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The check-in to offer now, worked out on a context of its own off the main actor.
    @concurrent
    public static func offer(in container: ModelContainer, at date: Date) async -> BlockCheckIn? {
        BlockReviewer(context: ModelContext(container)).offer(at: date)
    }

    /// The check-in to offer now: the active program is in its last week, runs
    /// at least three weeks or follows an earlier block, and the lifter hasn't
    /// answered it yet.
    public func offer(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> BlockCheckIn? {
        // The cheap tests first: most weeks are not a block's last.
        guard let program = activeProgram(), let schedule = program.calendar, schedule.hasStarted(now: date),
            !schedule.isStopped(on: date), schedule.week(of: date) == schedule.weeks,
            defaults.stringArray(forKey: Self.answerKey(program.id, endsOn: schedule.lastDate(week: schedule.weeks)))
                == nil
        else { return nil }
        return checkIn(for: program, at: date, calendar: calendar)
    }

    /// The check-in of the active program once its last week is over, worked
    /// out off the main actor, for `ProgramBook.startNextBlock(_:)`.
    @concurrent
    public static func ended(in container: ModelContainer, at date: Date) async -> BlockCheckIn? {
        BlockReviewer(context: ModelContext(container)).ended(at: date)
    }

    /// The check-in of the active program once its last week is over, for a
    /// lifter who trained in its last two weeks; nil otherwise, so a program
    /// left behind ends as it did before.
    public func ended(at date: Date = .now, calendar: Calendar = .current) -> BlockCheckIn? {
        // The cheap tests first: this runs at every foreground.
        guard let program = activeProgram(), let schedule = program.calendar, schedule.week(of: date) > schedule.weeks,
            trainedLately(program, before: schedule.lastDate(week: schedule.weeks), calendar: calendar)
        else { return nil }
        return checkIn(for: program, at: date, calendar: calendar)
    }

    /// The check-in for a program, answered or not: nil for a block too short for one.
    func checkIn(for program: Program, at date: Date = .now, calendar: Calendar) -> BlockCheckIn? {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        // The next phase is what's next.
        guard !context.laterPhases(of: program).contains(where: { $0.status == .waiting }) else { return nil }
        // A one-week test after an earlier run asks too.
        guard plan.weeks >= Self.checkInWeeks || blockNumber(of: program) > 1 else { return nil }
        let ends = schedule.lastDate(week: schedule.weeks)
        let starts = calendar.date(byAdding: .day, value: 1, to: ends) ?? ends
        let next = nextBlock(for: program, plan: plan, before: min(date, starts))
        return BlockCheckIn(next, program: program, plan: plan, endsOn: ends, startsOn: starts)
    }

    /// 1 for a lifter's first run of a program; 2 once a block of the same name ran before it.
    func blockNumber(of program: Program) -> Int {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created })
        // The phases of one program are one run of it.
        let runs = Set((Diagnostics.attempt { try context.fetch(descriptor) } ?? []).map { $0.phaseSeries ?? $0.id })
        return max(1, runs.count)
    }

    /// The lifter's answer: the changes switched off, or nil before they answer.
    static func answer(for checkIn: BlockCheckIn, defaults: UserDefaults) -> [String]? {
        defaults.stringArray(forKey: answerKey(checkIn.programID, endsOn: checkIn.endsOn))
    }

    static func answerKey(_ programID: String, endsOn: Date) -> String {
        "blockCheckIn.\(programID).\(LocalDate.string(for: endsOn))"
    }

    /// True when a workout on the program was logged in the block's last two weeks, up to its last day.
    private func trainedLately(_ program: Program, before lastDay: Date, calendar: Calendar) -> Bool {
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: lastDay)) ?? lastDay
        let since = calendar.date(byAdding: .day, value: -Self.activeDays, to: end) ?? end
        let id: String? = program.id
        let completed = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.programID == id && $0.statusRaw == completed && $0.startedAt >= since && $0.startedAt < end
            })
        descriptor.fetchLimit = 1
        return (Diagnostics.attempt { try context.fetchCount(descriptor) } ?? 0) > 0
    }

    func activeProgram() -> Program? {
        let active = Program.Status.active.rawValue
        var descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == active }, sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }
}
