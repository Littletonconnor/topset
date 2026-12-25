import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Reading the first month")
struct FirstMonthReadTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private var context: ModelContext { container.mainContext }

    @Test("the seeded new lifter's month leads with the chest press, and Today offers it")
    func seeded() throws {
        DemoSeed.apply(DemoSeed.Scenario.firstMonth.rawValue, to: context)
        let month = try #require(FirstMonth.read(context))
        #expect(month.workouts == 12)
        #expect(month.weeks == [3, 3, 3, 3])
        #expect(month.span.isOffered(on: LocalDate.string(for: .now)))
        #expect(month.best?.change == .weight(20))
        #expect(FirstMonthText.headline(month) == "Machine Chest Press is up 20 lb")
        #expect(month.others.count == 5)
        #expect(month.others.last?.change == .same)
    }

    @Test("a lifter past their first year has no first month")
    func experienced() throws {
        DemoSeed.apply(DemoSeed.Scenario.firstMonth.rawValue, to: context)
        try #require(Profile(context: context).current()).experience = .intermediate
        #expect(FirstMonth.span(in: context) == nil)
        #expect(FirstMonth.read(context) == nil)
    }
}
