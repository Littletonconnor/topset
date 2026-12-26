import Contracts
import Foundation
import SwiftData
import Training

/// Answering the coach's read: take the fix, turn it down, say the weight
/// loss is meant, or undo a fix taken. Each writes to the phone at once.
extension ProgramBook {
    /// Makes the fix's change, from this week's next workout on. False when
    /// the program has moved on and the change no longer fits it: the week
    /// stays unanswered, and Today works it out again.
    @discardableResult
    public func take(
        _ advice: CoachAdvice, from review: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> Bool {
        guard let program = findProgram(review.programID), let entries = make(advice.fix, in: program, at: date) else {
            Diagnostics.note("coach fix no longer fits", area: "coach", ["kind": .name(advice.answer.kind.rawValue)])
            markRead(review, defaults: defaults, at: date)
            return false
        }
        var memory = CoachMemory.read(defaults)
        if advice.fix.step == .gainWeight {
            memory.gainingAt = date
            WeightGoal.start(.gain, in: context, defaults: defaults, at: date)
        }
        memory.taken.append(
            .init(programID: program.id, week: review.week, at: date, advice: advice, entryIDs: entries.map(\.id)))
        memory.save(defaults)
        answered(review, defaults: defaults, at: date)
        Diagnostics.note("coach fix taken", area: "coach", ["kind": .name(advice.answer.kind.rawValue)])
        return true
    }

    /// Not now: gone for this week, and for the program the second time. A
    /// lift kept despite a limit, or a muscle left as it is, is the lifter's
    /// call, so it is asked once.
    public func turnDown(
        _ advice: CoachAdvice, from review: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now
    ) {
        var memory = CoachMemory.read(defaults)
        if advice.answer.kind == .losingWeight {
            memory.losingOnPurposeAt = date
            WeightGoal.start(.lose, in: context, defaults: defaults, at: date)
        } else {
            let times = [.limit, .gap].contains(advice.answer.kind) ? CoachMemory.enough : 1
            memory.turnedDown[CoachMemory.downKey(review.programID, advice.answer.key), default: 0] += times
        }
        memory.save(defaults)
        answered(review, defaults: defaults, at: date)
        Diagnostics.note("coach fix turned down", area: "coach", ["kind": .name(advice.answer.kind.rawValue)])
    }

    /// The fix taken after a week, for its page to say so.
    public func fixTaken(programID: String, week: Int, defaults: UserDefaults = .standard) -> CoachMemory.Taken? {
        CoachMemory.read(defaults).fix(programID: programID, week: week)
    }

    /// Whether undoing puts back exactly what the fix changed. Once the
    /// program has been edited again, the change log is the place to undo.
    public func canUndo(_ taken: CoachMemory.Taken) -> Bool {
        let number = findProgram(taken.programID)?.current?.number
        return entries(of: taken).allSatisfy { entry in
            entry.isUndoable && (entry.afterVersion == nil || entry.afterVersion == number)
        }
    }

    /// Puts the program back, and the answer with it.
    public func undo(_ taken: CoachMemory.Taken, defaults: UserDefaults = .standard, at date: Date = .now) {
        for entry in entries(of: taken) { undo(entry, at: date) }
        var memory = CoachMemory.read(defaults)
        memory.taken.removeAll { $0 == taken }
        if taken.advice.fix.step == .gainWeight {
            memory.gainingAt = nil
            if WeightGoal.read(defaults)?.startedAt == taken.at { WeightGoal.end(defaults) }
        }
        if case .sleepEarlier = taken.advice.fix.step { AppNotifications.dropBed() }
        memory.save(defaults)
        CheckInBuilder.setAnswered(false, programID: taken.programID, week: taken.week, defaults: defaults)
        defaults.set(date.timeIntervalSince1970, forKey: CheckInBuilder.openedAtKey)
        Diagnostics.note("coach fix undone", area: "coach", ["kind": .name(taken.advice.answer.kind.rawValue)])
    }

    /// The change-log lines the fix wrote: none for advice that changes no
    /// sets. Nil when the program can't take the change.
    private func make(_ fix: CoachFix, in program: Program, at date: Date) -> [ChangeEntry]? {
        if fix.step == .lighterWeek {
            let written = Set(lighterWeek(in: program, at: date).map(\.id))
            guard !written.isEmpty else { return nil }
            let log = Diagnostics.attempt { try context.fetch(ProgramQuery.changes()) } ?? []
            return log.filter { $0.overrideID.map(written.contains) ?? false }
        }
        if case .fewerLegSets = fix.step {
            let written = fewerLegSets(in: program, at: date)
            return written.isEmpty ? nil : written
        }
        guard !fix.changes.isEmpty else { return [] }
        guard let plan = program.current?.plan, let edited = Diagnostics.attempt({ try plan.applying(fix.changes) }),
            let version = save(edited, to: program, at: date)
        else { return nil }
        return [entry(creating: version, of: program)].compactMap { $0 }
    }

    private func entries(of taken: CoachMemory.Taken) -> [ChangeEntry] {
        let ids = Set(taken.entryIDs)
        guard !ids.isEmpty else { return [] }
        return (Diagnostics.attempt { try context.fetch(ProgramQuery.changes()) } ?? []).filter { ids.contains($0.id) }
    }

    private func answered(_ review: WeeklyCheckIn, defaults: UserDefaults, at date: Date) {
        CheckInBuilder.setAnswered(true, on: review, defaults: defaults)
        markRead(review, defaults: defaults, at: date)
    }
}
