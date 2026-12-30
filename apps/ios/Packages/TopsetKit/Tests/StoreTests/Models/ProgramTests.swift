import Contracts
import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Program")
struct ProgramTests {
    @Test("planned dates are the program's weekdays inside its weeks")
    func plannedDates() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let monday = ProgramBookTests.thisMonday
        let program = book.start(ProgramBookTests.plan, startOn: monday)
        let calendar = Calendar.current
        let days = (-7..<70).compactMap { calendar.date(byAdding: .day, value: $0, to: monday) }
        let planned = program.plannedDates(days)
        // Push A runs on Wednesdays for 8 weeks; none before the start or after the end.
        #expect(planned.count == 8)
        #expect(planned.allSatisfy { calendar.component(.weekday, from: $0) == 4 })
        #expect(planned.allSatisfy { $0 >= monday })
    }

    @Test("a rested day leaves its date, a moved one goes with it, and a lighter one stays")
    func changedDates() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let monday = ProgramBookTests.thisMonday
        let program = book.start(ProgramBookTests.plan, startOn: monday)
        let day = try #require(program.current?.plan.days.first)
        let calendar = Calendar.current
        func date(_ days: Int) throws -> Date {
            try #require(calendar.date(byAdding: .day, value: days, to: monday))
        }
        func planned() throws -> [Date] { program.plannedDates(try (0..<21).map(date)).sorted() }

        _ = try #require(book.changeThisWeek([.skipDay], day: day, in: program, at: monday))
        let friday = LocalDate.string(for: try date(11))
        _ = try #require(book.changeThisWeek([.moveDay(to: friday)], day: day, in: program, at: try date(7)))
        let lighter = AdjustOp.scaleLoad(slotKey: nil, pct: -10)
        _ = try #require(book.changeThisWeek([lighter], day: day, in: program, at: try date(14)))
        #expect(try planned() == [try date(11), try date(16)])

        // Moved back onto its own date a day later: the newest change wins.
        let wednesday = LocalDate.string(for: try date(9))
        _ = try #require(book.changeThisWeek([.moveDay(to: wednesday)], day: day, in: program, at: try date(8)))
        #expect(try planned() == [try date(9), try date(16)])
    }
}
