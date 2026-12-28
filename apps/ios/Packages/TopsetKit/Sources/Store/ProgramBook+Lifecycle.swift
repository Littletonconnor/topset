import Contracts
import Foundation
import SwiftData

/// Starting, stopping and resuming a program on a day, renaming and deleting one.
extension ProgramBook {
    /// Makes the program the active one from a day on: running a finished or
    /// stopped program again from the top, or moving the start of one that
    /// hasn't begun. Week 1 starts that day. The program it replaces runs until
    /// then, stops and moves to All programs, keeping its place.
    public func start(_ program: Program, on day: Date, at date: Date = .now, calendar: Calendar = .current) {
        program.status = makeWay(for: program, forStartOn: day, at: date) ? .waiting : .active
        program.endedAt = nil
        program.startedOn = LocalDate.string(for: day, calendar: calendar)
        program.resumes = []
        program.updatedAt = date
        upload(program, at: date)
        waitLaterPhases(of: program, at: date)
        save()
    }

    /// Stops the running program. It moves to All programs and keeps its place,
    /// so it can pick up again at the week it stopped in.
    public func stop(_ program: Program, at date: Date = .now) {
        guard program.status == .active else { return }
        markStopped(program, at: date)
        stopLaterPhases(of: program, at: date)
        context.insert(
            ChangeEntry(
                action: .programEnded, actorName: Actor.you.name, title: "You: stopped \(program.name)",
                detail: "Moved to All programs", programID: program.id, at: date))
        startWaiting(at: date)
        save()
    }

    /// The week a stopped program picks up at: the week it stopped in, from
    /// that week's first day, or the next one when every day of it was done.
    /// Nil once no week is left, or for the program running now.
    public func resumeWeek(of program: Program) -> Int? {
        guard program.status == .inactive || program.status == .ended,
            // A phase is behind once the next one runs, days missed or not.
            !context.laterPhases(of: program).contains(where: { $0.status == .active })
        else { return nil }
        return nextWeek(of: program, stoppedAt: program.endedAt ?? .now)
    }

    /// The week a program stopped at `date` goes on from: that week, or the
    /// next when every day of it was done. Nil once no week is left.
    func nextWeek(of program: Program, stoppedAt date: Date) -> Int? {
        guard let plan = program.current?.plan, let calendar = program.calendar, calendar.hasStarted(now: date)
        else { return nil }
        let stopped = max(1, calendar.week(of: date))
        guard stopped <= calendar.weeks else { return nil }
        // Left again in an easy week: the week it led to is still the one to go on from.
        if calendar.isEasy(week: stopped) { return stopped < calendar.weeks ? stopped + 1 : nil }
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
        if weeks.week(of: day) != week || weeks.isStopped(on: day) {
            program.resumes.append(ProgramResume(stopped: stopped, resumed: day, week: week))
        }
        program.status = .active
        program.endedAt = nil
        program.updatedAt = date
        upload(program, at: date)
        waitLaterPhases(of: program, at: date)
        save()
        Diagnostics.note("program resumed", area: "programs", ["week": .int(week)])
        refitMaxDay(at: date)
    }

    /// Stops whichever program runs now, other than `program`.
    private func stopActive(besides program: Program?, at date: Date) {
        guard let previous = activeProgram(), previous.id != program?.id else { return }
        markStopped(previous, at: date)
        stopLaterPhases(of: previous, at: date)
    }

    /// Clears the way for a program starting on a day, and says whether it
    /// waits for it. With nothing running, or a start today, the new one takes
    /// over at once.
    func makeWay(for program: Program? = nil, forStartOn day: Date, at date: Date) -> Bool {
        for other in waitingPrograms() where other.id != program?.id { markStopped(other, at: date) }
        guard let running = activeProgram(), running.id != program?.id,
            Self.keepsRunning(running, untilStartOn: day, now: date)
        else {
            stopActive(besides: program, at: date)
            return false
        }
        // An accepted draft makes the server stop it, so it hears again that this one still runs.
        upload(running, at: date)
        return true
    }

    /// Whether a program goes on until another one's first day: it is in one of its weeks, and that day is still ahead.
    public static func keepsRunning(_ program: Program, untilStartOn day: Date, now: Date = .now) -> Bool {
        let calendar = Calendar.current
        guard let weeks = program.calendar, weeks.hasStarted(now: now), weeks.week(of: now) <= weeks.weeks else {
            return false
        }
        return calendar.startOfDay(for: day) > calendar.startOfDay(for: now)
    }

    /// The program that starts on a later day, while another runs until then: the first of them, with several phases.
    public func waitingProgram() -> Program? { waitingPrograms().first }

    /// Soonest first.
    private func waitingPrograms() -> [Program] {
        let waiting = Program.Status.waiting.rawValue
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == waiting },
            sortBy: [SortDescriptor(\.startedOn), SortDescriptor(\.phaseNumber)])
        return Diagnostics.attempt { try context.fetch(descriptor) } ?? []
    }

    /// Hands over to the waiting program: on its first day, or before it once
    /// nothing else runs. The one before it ends the day before. A phase holds
    /// for a lifter who has been away, so they pick up the one they left.
    /// Returns true when a program took over.
    @discardableResult
    public func startWaiting(at date: Date = .now) -> Bool {
        if let running = activeProgram() { relinkPhases(after: running, at: date) }
        guard let next = waitingProgram(), let calendar = next.calendar else { return false }
        if let running = activeProgram() {
            let isOver = running.calendar.map { $0.week(of: date) > $0.weeks } ?? true
            guard isOver || calendar.hasStarted(now: date) else { return false }
            let follows = next.phaseSeries != nil && next.phaseSeries == running.phaseSeries
            guard !follows || (layoff(of: running, at: date) == nil && timeOff(of: running, at: date) == nil) else {
                return false
            }
            markStopped(running, at: min(date, calendar.firstDay.addingTimeInterval(-1)))
            running.updatedAt = date
            if follows {
                carryMaxes(from: running, to: next, at: date)
            } else {
                stopLaterPhases(of: running, at: date)
            }
        }
        next.status = .active
        next.updatedAt = date
        upload(next, at: date)
        save()
        Diagnostics.note("waiting program started", area: "programs", ["weeks": .int(calendar.weeks)])
        return true
    }

    func markStopped(_ program: Program, at date: Date) {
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
        nameAlike(program, at: date)
        save()
    }

    /// Deletes the program and its versions, here and on the server.
    /// Workouts logged on it stay in History.
    public func delete(_ program: Program, at date: Date = .now) {
        closeUpPhases(deleting: program, at: date)
        Outbox.enqueue(.deleteProgram, recordID: program.id, in: context, at: date)
        context.delete(program)
        startWaiting(at: date)
        save()
    }
}

extension ProgramResume {
    /// Starts week `week` again on a day; the days since it stopped count in no week.
    init(stopped: Date, resumed: Date, week: Int, easy: Bool = false) {
        self.init(
            stoppedOn: LocalDate.string(for: min(stopped, resumed)), resumedOn: LocalDate.string(for: resumed),
            week: week, easy: easy)
    }
}
