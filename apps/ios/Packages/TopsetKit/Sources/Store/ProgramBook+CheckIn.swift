import Contracts
import Foundation
import SwiftData

/// The block check-in: offered in a program's last week, answered with a
/// switch per change, and the next block started the day after the block
/// ends, whether the lifter answered or not. Unanswered, the next block runs
/// the same plan. The lifter's switches stay on this phone until then.
extension ProgramBook {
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

    /// The changes the lifter switched off, once they said to keep going; nil before.
    public func answer(to checkIn: BlockCheckIn, defaults: UserDefaults = .standard) -> Set<String>? {
        BlockReviewer.answer(for: checkIn, defaults: defaults).map(Set.init)
    }

    /// Starts the next block once the active one has ended, working the
    /// check-in out here; the app works it out off the main actor through
    /// `BlockReviewer.ended(in:at:)` and calls `startNextBlock(_:)`.
    @discardableResult
    public func startNextBlock(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> Program? {
        guard let checkIn = BlockReviewer(context: context).ended(at: date, calendar: calendar) else { return nil }
        return startNextBlock(checkIn, at: date, defaults: defaults, calendar: calendar)
    }

    /// Starts the block after an ended one, from its check-in: the same plan
    /// from week 1, with the changes the lifter kept on. Nothing starts when
    /// that program is no longer the active one. Returns the new block.
    @discardableResult
    public func startNextBlock(
        _ checkIn: BlockCheckIn, at date: Date = .now, defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) -> Program? {
        guard let program = activeProgram(), program.id == checkIn.programID, let current = program.current?.plan
        else { return nil }
        let off = BlockReviewer.answer(for: checkIn, defaults: defaults)
        let today = calendar.startOfDay(for: date)
        // A block that ended a week or more ago starts today, never in its own second week.
        let late = (calendar.dateComponents([.day], from: checkIn.startsOn, to: today).day ?? 0) >= 7
        // Unanswered, every change stays off: the next block runs the same plan.
        let plan = checkIn.plan(from: current, off: off.map(Set.init) ?? Set(checkIn.changes.map(\.id)))
        let next = start(plan, startOn: late ? today : checkIn.startsOn, at: date)
        BringUpRun.follow(from: program.id, to: next.id, defaults: defaults)
        defaults.removeObject(forKey: BlockReviewer.answerKey(checkIn.programID, endsOn: checkIn.endsOn))
        Diagnostics.note(
            "next block started", area: "programs",
            ["answered": .bool(off != nil), "changes": .int(off.map { checkIn.changes.count - $0.count } ?? 0)])
        return next
    }
}
