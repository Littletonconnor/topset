import Contracts
import Foundation
import SwiftData

/// Starting, stopping and resuming a program on a day, renaming and deleting one.
extension ProgramBook {
    /// Makes the program the active one from a day on: running a finished or
    /// stopped program again from the top, or moving the start of one that
    /// hasn't begun. Week 1 starts that day. The program it replaces stops and
    /// moves to All programs, keeping its place.
    public func start(_ program: Program, on day: Date, at date: Date = .now, calendar: Calendar = .current) {
        stopActive(besides: program, at: date)
        program.status = .active
        program.endedAt = nil
        program.startedOn = LocalDate.string(for: day, calendar: calendar)
        program.resumes = []
        program.updatedAt = date
        upload(program, at: date)
        save()
    }

    /// Stops the running program. It moves to All programs and keeps its place,
    /// so it can pick up again at the week it stopped in.
    public func stop(_ program: Program, at date: Date = .now) {
        guard program.status == .active else { return }
        markStopped(program, at: date)
        context.insert(
            ChangeEntry(
                action: .programEnded, actorName: Actor.you.name, title: "You: stopped \(program.name)",
                detail: "Moved to All programs", programID: program.id, at: date))
        save()
    }

    /// The week a stopped program picks up at: the week it stopped in, from
    /// that week's first day, or the next one when every day of it was done.
    /// Nil once no week is left, or for the program running now.
    public func resumeWeek(of program: Program) -> Int? {
        guard program.status != .active, let plan = program.current?.plan, let calendar = program.calendar,
            calendar.hasStarted(now: program.endedAt ?? .now)
        else { return nil }
        let stopped = max(1, calendar.week(of: program.endedAt ?? .now))
        guard stopped <= calendar.weeks else { return nil }
        let first = calendar.firstDate(week: stopped)
        let last = calendar.lastDate(week: stopped).addingTimeInterval(86_400)
        let programID: String? = program.id
        let completed = Workout.Status.completed.rawValue
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.programID == programID && $0.statusRaw == completed && $0.startedAt >= first && $0.startedAt < last
            })
        let log = ProgramLog(
            programID: program.id, workouts: Diagnostics.attempt { try context.fetch(descriptor) } ?? [])
        let done = calendar.done(week: stopped, days: plan.days, log: log)
        let week = plan.days.allSatisfy { done[$0.dayKey] != nil } ? stopped + 1 : stopped
        return week <= calendar.weeks ? week : nil
    }

    /// Picks a stopped program up again on a day, at the week `resumeWeek`
    /// names: that week starts on the day, and the days it was stopped count
    /// in no week. Back within the same week, it carries on as if it never
    /// stopped. The program it replaces stops and keeps its place too.
    public func resume(_ program: Program, on day: Date = .now, at date: Date = .now, calendar: Calendar = .current) {
        guard let week = resumeWeek(of: program), let weeks = program.calendar else { return }
        stopActive(besides: program, at: date)
        let stopped = program.endedAt ?? date
        let carriesOn = weeks.week(of: day) == week && !weeks.isStopped(on: day)
        if !carriesOn {
            program.resumes.append(
                ProgramResume(
                    stoppedOn: LocalDate.string(for: min(stopped, day), calendar: calendar),
                    resumedOn: LocalDate.string(for: day, calendar: calendar), week: week))
        }
        program.status = .active
        program.endedAt = nil
        program.updatedAt = date
        upload(program, at: date)
        save()
        Diagnostics.note("program resumed", area: "programs", ["week": .int(week)])
    }

    /// Stops whichever program runs now, other than `program`.
    private func stopActive(besides program: Program, at date: Date) {
        guard let previous = activeProgram(), previous.id != program.id else { return }
        markStopped(previous, at: date)
    }

    private func markStopped(_ program: Program, at date: Date) {
        program.status = .inactive
        program.endedAt = date
        program.updatedAt = date
        upload(program, at: date)
    }

    /// Starts the active program early when one of its days was already logged
    /// before its first day: from another phone, an AI's log, or a version of
    /// the app that kept the planned start. Returns true when the start moved.
    @discardableResult
    public func catchUpEarlyStart(at date: Date = .now) -> Bool {
        guard let program = activeProgram(), let calendar = program.calendar, !calendar.hasStarted(now: date)
        else { return false }
        let programID: String? = program.id
        let completed = Workout.Status.completed.rawValue
        let first = calendar.firstDay
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.programID == programID && $0.statusRaw == completed && $0.startedAt < first })
        let log = ProgramLog(
            programID: program.id, workouts: Diagnostics.attempt { try context.fetch(descriptor) } ?? [])
        guard let early = calendar.earlyStart(log: log) else { return false }
        start(program, on: early, at: date)
        Diagnostics.note("program started early", area: "programs", ["workouts": .int(log.logged.count)])
        return true
    }

    /// Renames a program, here and on the server. Its versions keep their own names.
    public func rename(_ program: Program, to name: String, at date: Date = .now) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != program.name else { return }
        program.name = String(trimmed.prefix(60))
        program.updatedAt = date
        upload(program, at: date)
        save()
    }

    /// Deletes the program and its versions, here and on the server.
    /// Workouts logged on it stay in History.
    public func delete(_ program: Program, at date: Date = .now) {
        Outbox.enqueue(.deleteProgram, recordID: program.id, in: context, at: date)
        context.delete(program)
        save()
    }
}
