import Foundation
import SwiftData

/// Starting a program now, and deleting one.
extension ProgramBook {
    /// Makes the program the active one, with week 1 this week: for an AI's
    /// program that would otherwise wait for next Monday, or one ended or
    /// replaced earlier. The program it replaces moves to Your programs.
    public func startThisWeek(_ program: Program, at date: Date = .now, calendar: Calendar = .current) {
        let lastWeek = calendar.date(byAdding: .day, value: -6, to: date) ?? date
        let monday = ProgramCalendar.nextMonday(after: lastWeek, calendar: calendar)
        if let previous = activeProgram(), previous.id != program.id {
            previous.status = .inactive
            previous.endedAt = date
            previous.updatedAt = date
            upload(previous, at: date)
        }
        program.status = .active
        program.endedAt = nil
        program.startedOn = LocalDate.string(for: monday, calendar: calendar)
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
