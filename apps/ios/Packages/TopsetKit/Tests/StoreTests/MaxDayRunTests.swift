import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("The build-up to a max day")
struct MaxDayRunTests {
    private static func day(_ days: Int) -> Date { ProgramBookTests.day(days) }

    private func run(from: Int = 0) -> MaxDayRun {
        MaxDayRun(day: Self.day(40), startedOn: Self.day(from), lifts: [ProgramBookMaxDayTests.squat])
    }

    @Test("weeks count back from the day, and a short build-up starts later")
    func weeks() {
        #expect([0, 7, 14, 21, 28, 35].map { run().week(on: Self.day($0)) } == [1, 2, 3, 4, 5, 6])
        #expect(run().week(on: Self.day(40)) == nil)
        #expect(run().week(on: Self.day(-1)) == nil)
        #expect(run(from: 14).firstWeek == 3)
    }

    @Test("Today says rest for two days, then leads with the day, and lets it go after one more")
    func today() throws {
        let defaults = try #require(UserDefaults(suiteName: "max-day-\(UUID().uuidString)"))
        let said = [37, 38, 39, 40, 41, 42].map { run().today(at: Self.day($0), defaults: defaults) }
        #expect(said == [nil, .rest, .rest, .day, .day, nil])
        run().save(defaults)
        #expect(MaxDayRun.current(defaults, at: Self.day(41)) == run())
        #expect(MaxDayRun.current(defaults, at: Self.day(42)) == nil)
    }
}
