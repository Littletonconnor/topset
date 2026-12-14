import Foundation
import SwiftData

/// Starting a program on a day, renaming and deleting one.
extension ProgramBook {
    /// Makes the program the active one from a day on: running a finished or
    /// replaced program again, or moving the start of one that hasn't begun.
    /// Week 1 starts that day. The program it replaces moves to All programs.
    public func start(_ program: Program, on day: Date, at date: Date = .now, calendar: Calendar = .current) {
        if let previous = activeProgram(), previous.id != program.id {
            previous.status = .inactive
            previous.endedAt = date
            previous.updatedAt = date
            upload(previous, at: date)
        }
        program.status = .active
        program.endedAt = nil
        program.startedOn = LocalDate.string(for: day, calendar: calendar)
        program.updatedAt = date
        upload(program, at: date)
        save()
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
        let log = ProgramLog(programID: program.id, workouts: (try? context.fetch(descriptor)) ?? [])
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
