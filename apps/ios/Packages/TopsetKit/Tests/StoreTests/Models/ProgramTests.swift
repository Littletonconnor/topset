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
}
