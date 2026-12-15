import Contracts
import Foundation
import Store
import SwiftData
import Testing

extension ProgramBookTests {
    @Test("a rest day the lifter set shows on its planned date, and goes once undone")
    func datedRestDay() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        book.changeThisWeek([.skipDay], day: day, in: program)
        let changes = book.datedChanges(in: program, weeks: 1...1)
        #expect(changes.map(\.dayKey) == [day.dayKey])
        #expect(changes.first?.kind == .rest)
        #expect(changes.first?.summary == "Rest day")
        #expect(changes.first?.reason == nil)
        let weekday = try #require(day.weekday)
        #expect(changes.first?.plannedOn == program.calendar?.date(week: 1, weekday: weekday))
        let entry = try #require(try self.changes().first { $0.action == .overrideAdded })
        book.undo(entry)
        #expect(book.datedChanges(in: program, weeks: 1...1).isEmpty)
    }

    @Test("a span finds the weeks it touches, inside the program")
    func datedSpan() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        book.changeThisWeek([.changeSets(slotKey: nil, delta: -1)], day: day, in: program)
        let before = Self.thisMonday.addingTimeInterval(-30 * 86_400)
        #expect(book.datedChanges(in: program, from: before, to: Self.thisMonday).count == 1)
        #expect(book.datedChanges(in: program, from: before, to: before).isEmpty)
    }
}
