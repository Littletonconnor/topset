import Foundation
import SwiftData

/// Starting a program on a day, renaming and deleting one.
extension ProgramBook {
    /// Makes the program the active one from a day on: running a finished or
    /// replaced program again, or moving the start of one that hasn't begun.
    /// Week 1 is the week of that day. The program it replaces moves to All programs.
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
