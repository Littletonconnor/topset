import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Demo seed: max day")
struct DemoSeedMaxDayTests {
    let container: ModelContainer
    private let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "demo-seed-\(UUID().uuidString)"))
    }

    @Test("max-day opens on the day with all three lifts to test")
    func theDay() throws {
        DemoSeed.apply("max-day", to: container.mainContext, defaults: defaults)
        let run = try #require(MaxDayRun.current(defaults))
        #expect(run.today(defaults: defaults) == .day)
        #expect(run.testing(defaults).count == 3)
        // Every heavy rep in week 5 went up as planned.
        #expect(run.lifts.allSatisfy { $0.shownLb != nil })
    }

    @Test("max-week has the squat's last heavy workout today")
    func theHeavyRep() throws {
        DemoSeed.apply("max-week", to: container.mainContext, defaults: defaults)
        let program = try #require(ProgramBook(context: container.mainContext, defaults: defaults).activeProgram())
        let day = try #require(program.current?.plan.days.first { $0.name == "Lower B" })
        let workout = WorkoutLog(context: container.mainContext, defaults: defaults).start(day, for: nil)
        let squat = try #require(workout.orderedExercises.first { $0.exerciseID == "back-squat" })
        let work = squat.orderedSets.filter { $0.type.isWork }
        #expect(work.map(\.reps) == [1, 2, 2])
        // To the nearest plate, in whichever unit this phone is in.
        #expect(abs((work.first?.loadLb ?? 0) - 295) < 5)
    }
}
