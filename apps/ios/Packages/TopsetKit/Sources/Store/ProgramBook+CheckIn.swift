import Contracts
import Foundation
import SwiftData

/// The block check-in: offered in a program's last week, answered with a
/// switch per change, and the next block started the day after the block
/// ends, whether the lifter answered or not. Unanswered, the next block runs
/// the same plan. The lifter's switches stay on this phone until then.
extension ProgramBook {
    /// Blocks shorter than this end without a check-in.
    public static let checkInWeeks = 3
    /// The next block starts only for a lifter who trained in the block's last this many days.
    static let activeDays = 14

    /// The check-in to offer now: the active program is in its last week,
    /// runs at least three weeks, and the lifter hasn't answered it yet.
    public func blockCheckIn(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> BlockCheckIn? {
        // The cheap tests first: every Home refresh asks, and most weeks are not a block's last.
        guard let program = activeProgram(), let schedule = program.calendar, schedule.weeks >= Self.checkInWeeks,
            schedule.hasStarted(now: date), !schedule.isStopped(on: date), schedule.week(of: date) == schedule.weeks,
            defaults.stringArray(forKey: Self.answerKey(program.id, endsOn: schedule.lastDate(week: schedule.weeks)))
                == nil
        else { return nil }
        return checkIn(for: program, calendar: calendar)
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
        guard let program = activeProgram(), let current = program.current?.plan,
            let checkIn = checkIn(for: program, calendar: calendar),
            let schedule = program.calendar, schedule.week(of: date) > schedule.weeks,
            trainedLately(program, before: checkIn.startsOn, calendar: calendar)
        else { return nil }
        let off = answer(for: checkIn, defaults: defaults)
        let today = calendar.startOfDay(for: date)
        // A block that ended a week or more ago starts today, never in its own second week.
        let late = (calendar.dateComponents([.day], from: checkIn.startsOn, to: today).day ?? 0) >= 7
        let plan = checkIn.plan(from: current, off: Set(off ?? []))
        let next = start(plan, startOn: late ? today : checkIn.startsOn, at: date)
        defaults.removeObject(forKey: Self.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        Diagnostics.note(
            "next block started", area: "programs",
            ["answered": .bool(off != nil), "changes": .int(checkIn.changes.count - (off?.count ?? 0))])
        return next
    }

    /// The check-in for a program, answered or not: nil for a block too short for one.
    func checkIn(for program: Program, calendar: Calendar) -> BlockCheckIn? {
        guard let plan = program.current?.plan, plan.weeks >= Self.checkInWeeks, let schedule = program.calendar
        else { return nil }
        let ends = schedule.lastDate(week: schedule.weeks)
        let starts = calendar.date(byAdding: .day, value: 1, to: ends) ?? ends
        // Training's block review fills in the changes, the purpose and the
        // groups kept; until then the next block runs the same plan.
        return BlockCheckIn(
            programID: program.id, block: blockNumber(of: program), weeks: plan.weeks,
            lighterLastWeek: plan.deload?.weeks.contains(plan.weeks) ?? false, endsOn: ends, startsOn: starts)
    }

    /// 1 for a lifter's first run of a program; 2 once a block of the same name ran before it.
    func blockNumber(of program: Program) -> Int {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created })
        return max(1, (try? context.fetchCount(descriptor)) ?? 1)
    }

    /// True when a workout on the program was logged in the block's last two weeks.
    private func trainedLately(_ program: Program, before end: Date, calendar: Calendar) -> Bool {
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
