import Contracts
import Foundation
import Store
import SwiftData
import Testing

extension ProgramBookTests {
    @Test("Start this week moves an AI's program from next Monday to this week")
    func startThisWeekMovesStart() throws {
        let nextMonday = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let program = book.start(Self.plan, startOn: nextMonday)
        book.startThisWeek(program)
        #expect(program.startedOn == LocalDate.string(for: Self.thisMonday))
        #expect(program.calendar?.hasStarted() == true)
        #expect(program.status == .active)
    }

    @Test("Start this week brings an ended program back and moves the running one aside")
    func startThisWeekRestarts() throws {
        let first = book.start(Self.plan, startOn: Self.thisMonday)
        book.end(first)
        let second = book.start(Self.plan, startOn: Self.thisMonday)
        book.startThisWeek(first)
        #expect(first.status == .active)
        #expect(first.endedAt == nil)
        #expect(second.status == .inactive)
        #expect(book.activeProgram()?.id == first.id)
    }

    @Test("deleting a program removes it and queues only the delete")
    func deleteProgram() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let id = program.id
        book.delete(program)
        #expect(try container.mainContext.fetch(FetchDescriptor<Program>()).isEmpty)
        #expect(try container.mainContext.fetch(FetchDescriptor<ProgramVersion>()).isEmpty)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.map(\.key) == ["delete_program:\(id)"])
    }
}
