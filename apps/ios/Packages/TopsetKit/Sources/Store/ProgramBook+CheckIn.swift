import Contracts
import Foundation
import SwiftData

/// The block check-in: offered in a program's last week, answered with a
/// switch per change, and the next block started the day after the block
/// ends, whether the lifter answered or not. Unanswered, the next block runs
/// the same plan. The lifter's switches stay on this phone until then.
extension ProgramBook {
    /// The next block starts only for a lifter who trained in the block's last this many days.
    static let activeDays = 14

    /// The check-in to offer now; Home works it out off the main actor through `BlockReviewer`.
    public func blockCheckIn(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> BlockCheckIn? {
        BlockReviewer(context: context).offer(at: date, defaults: defaults, calendar: calendar)
    }

    /// The lifter's answer: the changes switched off. The next block starts the
    /// day after this one ends, with every other change applied.
    public func answer(
        _ checkIn: BlockCheckIn, off: Set<String>, defaults: UserDefaults = .standard
    ) {
        defaults.set(off.sorted(), forKey: BlockReviewer.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        defaults.set(Date.now.timeIntervalSince1970, forKey: BlockReviewer.answeredAtKey)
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
            let checkIn = BlockReviewer(context: context).checkIn(for: program, at: date, calendar: calendar)
        else { return nil }
        let off = BlockReviewer.answer(for: checkIn, defaults: defaults)
        let today = calendar.startOfDay(for: date)
        // A block that ended a week or more ago starts today, never in its own second week.
        let late = (calendar.dateComponents([.day], from: checkIn.startsOn, to: today).day ?? 0) >= 7
        // Unanswered, every change stays off: the next block runs the same plan.
        let plan = checkIn.plan(from: current, off: off.map(Set.init) ?? Set(checkIn.changes.map(\.id)))
        let next = start(plan, startOn: late ? today : checkIn.startsOn, at: date)
        defaults.removeObject(forKey: BlockReviewer.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        Diagnostics.note(
            "next block started", area: "programs",
            ["answered": .bool(off != nil), "changes": .int(off.map { checkIn.changes.count - $0.count } ?? 0)])
        return next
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
}
