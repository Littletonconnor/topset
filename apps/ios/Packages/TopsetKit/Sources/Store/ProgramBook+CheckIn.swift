import Contracts
import Foundation
import SwiftData

/// The block check-in: offered in a program's last week, answered with a
/// switch per change, and the next block started the day after the block
/// ends, whether the lifter answered or not. Unanswered, the next block runs
/// the same plan. The lifter's switches stay on this phone until then.
extension ProgramBook {
    /// Blocks shorter than this end without a check-in.
    nonisolated public static let checkInWeeks = 3
    /// The next block starts only for a lifter who trained in the block's last this many days.
    static let activeDays = 14

    /// The check-in to offer now: the active program is in its last week,
    /// runs at least three weeks or follows an earlier block, and the lifter hasn't answered it yet.
    public func blockCheckIn(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> BlockCheckIn? {
        // The cheap tests first: every Home refresh asks, and most weeks are not a block's last.
        guard let program = activeProgram(), let schedule = program.calendar, schedule.hasStarted(now: date),
            !schedule.isStopped(on: date), schedule.week(of: date) == schedule.weeks,
            defaults.stringArray(forKey: Self.answerKey(program.id, endsOn: schedule.lastDate(week: schedule.weeks)))
                == nil
        else { return nil }
        // The review reads every lift's sessions, so Home's refreshes reuse it until a day,
        // a version or a workout changes it.
        let workouts = (try? context.fetchCount(WorkoutQuery.completed(programID: program.id))) ?? 0
        let key = "\(program.id).\(program.current?.number ?? 0).\(workouts).\(LocalDate.string(for: date))"
        if let cached = CheckInCache.entry, cached.key == key { return cached.checkIn }
        let checkIn = checkIn(for: program, at: date, calendar: calendar)
        CheckInCache.entry = (key, checkIn)
        return checkIn
    }

    /// The lifter's answer: the changes switched off. The next block starts the
    /// day after this one ends, with every other change applied.
    public func answer(
        _ checkIn: BlockCheckIn, off: Set<String>, defaults: UserDefaults = .standard
    ) {
        defaults.set(off.sorted(), forKey: Self.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        defaults.set(Date.now.timeIntervalSince1970, forKey: Self.answeredAtKey)
        Diagnostics.note(
            "block check-in answered", area: "programs",
            ["changes": .int(checkIn.changes.count), "switched_off": .int(off.count)])
    }

    /// Starts the next block once the active one has ended: the same plan from
    /// week 1, with the changes the lifter kept on. Nothing starts for a
    /// lifter who logged none of the block's last two weeks, so a program
    /// left behind ends as it did before. Returns the new block.
    @discardableResult
    public func startNextBlock(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> Program? {
        // The cheap tests first: this runs at every foreground.
        guard let program = activeProgram(), let current = program.current?.plan,
            let schedule = program.calendar, schedule.week(of: date) > schedule.weeks,
            trainedLately(program, before: schedule.lastDate(week: schedule.weeks), calendar: calendar),
            let checkIn = checkIn(for: program, at: date, calendar: calendar)
        else { return nil }
        let off = answer(for: checkIn, defaults: defaults)
        let today = calendar.startOfDay(for: date)
        // A block that ended a week or more ago starts today, never in its own second week.
        let late = (calendar.dateComponents([.day], from: checkIn.startsOn, to: today).day ?? 0) >= 7
        // Unanswered, every change stays off: the next block runs the same plan.
        let plan = checkIn.plan(from: current, off: off.map(Set.init) ?? Set(checkIn.changes.map(\.id)))
        let next = start(plan, startOn: late ? today : checkIn.startsOn, at: date)
        defaults.removeObject(forKey: Self.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        Diagnostics.note(
            "next block started", area: "programs",
            ["answered": .bool(off != nil), "changes": .int(off.map { checkIn.changes.count - $0.count } ?? 0)])
        return next
    }

    /// The check-in for a program, answered or not: nil for a block too short for one.
    func checkIn(for program: Program, at date: Date = .now, calendar: Calendar) -> BlockCheckIn? {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        let block = blockNumber(of: program)
        // A one-week test block in a run of blocks has its check-in too.
        guard plan.weeks >= Self.checkInWeeks || block > 1 else { return nil }
        let ends = schedule.lastDate(week: schedule.weeks)
        let starts = calendar.date(byAdding: .day, value: 1, to: ends) ?? ends
        let next = nextBlock(for: program, plan: plan, before: min(date, starts))
        return BlockCheckIn(next, program: program, plan: plan, block: block, endsOn: ends, startsOn: starts)
    }

    /// 1 for a lifter's first run of a program; 2 once a block of the same name ran before it.
    func blockNumber(of program: Program) -> Int {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created })
        return max(1, (try? context.fetchCount(descriptor)) ?? 1)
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
        return ((try? context.fetchCount(descriptor)) ?? 0) > 0
    }

    private func answer(for checkIn: BlockCheckIn, defaults: UserDefaults) -> [String]? {
        defaults.stringArray(forKey: Self.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
    }

    /// When the lifter last answered a check-in, so Home can drop its card.
    public static let answeredAtKey = "blockCheckIn.answeredAt"

    private static func answerKey(_ programID: String, endsOn: Date) -> String {
        "blockCheckIn.\(programID).\(LocalDate.string(for: endsOn))"
    }
}

/// The last check-in worked out, by program, version, workouts logged and day.
@MainActor
private enum CheckInCache {
    static var entry: (key: String, checkIn: BlockCheckIn?)?
}
