import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Demo seed: workouts under way")
struct DemoSeedWorkoutTests {
    let container: ModelContainer

    init() throws { container = try TopsetStore.makeContainer(inMemory: true) }

    @Test("every-kind has a lift of each kind to log, a superset and warm-ups")
    func everyKindIsThere() throws {
        let context = container.mainContext
        DemoSeed.apply(DemoSeed.Scenario.everyKind.rawValue, to: context)
        let workout = try #require(WorkoutLog(context: context).activeWorkout())
        let kinds = Set(workout.exercises.compactMap { Catalog.exercise($0.exerciseID)?.tracking })
        #expect(kinds.count == 7)
        #expect(workout.blocks.contains { $0.count == 2 })
        let sets = workout.exercises.flatMap(\.sets)
        #expect(sets.contains { $0.type == .warmup })
        #expect(!sets.contains { $0.isLogged })
    }
}
