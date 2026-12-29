import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Live workout keypad context")
struct LiveWorkoutScreenEntryTests {
    @Test("a set's first RPE and a harder correction move the loads; an easier one or a clear never does")
    func ratingMovesNext() {
        #expect(LiveWorkoutScreen.ratingMovesNext(was: nil, now: 9))
        #expect(LiveWorkoutScreen.ratingMovesNext(was: 8, now: 9))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: 9, now: 8))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: 8, now: nil))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: nil, now: nil))
    }

    @Test("a lighter day names its lift on a superset's page")
    func lighterLine() {
        #expect(LiveWorkoutScreen.lighterLine(175, of: nil) == "A lighter day: 175 lb")
        #expect(LiveWorkoutScreen.lighterLine(175, of: "Leg Press") == "A lighter day for Leg Press: 175 lb")
    }

    @Test("a set's plates come from the lifter's own bar, and only on a straight bar")
    func platesOfTheirGym() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        for lift in [bench, press] { log.update(lift.orderedSets[0], loadLb: 85, reps: 5) }
        var gym = GymInput.standard
        #expect(LiveWorkoutScreen.plates(for: bench.orderedSets[0], gym: gym)?.hasSuffix("45 lb bar: 10 + 10") == true)
        gym.barLb = 35
        #expect(LiveWorkoutScreen.plates(for: bench.orderedSets[0], gym: gym)?.hasSuffix("35 lb bar: 25") == true)
        #expect(LiveWorkoutScreen.plates(for: press.orderedSets[0], gym: gym) == nil)
    }
}
