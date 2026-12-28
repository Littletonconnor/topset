import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Demo seed: time off")
struct DemoSeedTimeOffTests {
    @Test("time-off is ten days off with a week missed, on any day of the week")
    func timeOffMissesAWeek() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        DemoSeed.apply("time-off", to: context)
        let book = ProgramBook(context: context)
        let program = try #require(book.activeProgram())
        let ask = try #require(book.timeOff(of: program))
        #expect(ask.week == 3)
        #expect(ask.now == 5)
        #expect(ask.done.prefix(4) == [2, 2, 2, 0])
    }
}
