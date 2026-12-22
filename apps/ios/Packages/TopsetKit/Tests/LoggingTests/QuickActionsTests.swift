import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Logging and resting with the app closed")
struct QuickActionsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Bench with two sets at 185 × 8 and a 2:30 rest, then a row.
    private func workout() throws -> Workout {
        let workout = log.start(name: "Upper A")
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        bench.restSeconds = 150
        for set in bench.orderedSets.dropFirst(2) { log.delete(set) }
        for set in bench.orderedSets { log.update(set, loadLb: 185, reps: 8) }
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        for set in row.orderedSets { log.update(set, loadLb: 135, reps: 10) }
        return workout
    }

    @Test("logs the next set as planned, starts its rest and says both")
    func logs() throws {
        let workout = try workout()
        let outcome = QuickActions.logNextSet(in: container.mainContext)
        #expect(outcome.reply == "Logged Barbell Bench Press, set 1 of 2: 185 × 8. Rest 2:30.")
        #expect(outcome.workout?.id == workout.id)
        let first = try #require(workout.orderedExercises.first?.orderedSets.first)
        #expect(first.isLogged)
        #expect(first.via == .liveActivity)
        #expect(workout.restEndsAt != nil)
    }

    @Test("after a lift's last set, names the next lift instead of a rest")
    func namesNextLift() throws {
        let workout = try workout()
        _ = QuickActions.logNextSet(in: container.mainContext)
        let count = try #require(workout.orderedExercises.last?.orderedSets.count)
        #expect(
            QuickActions.logNextSet(in: container.mainContext).reply
                == "Logged Barbell Bench Press, set 2 of 2: 185 × 8. Next: Barbell Row, set 1 of \(count): 135 × 10.")
        #expect(workout.restEndsAt == nil)
    }

    @Test("a set missing its weight logs nothing and asks for it")
    func missingNumber() throws {
        let workout = try workout()
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.update(set, loadLb: nil, reps: 8)
        #expect(
            QuickActions.logNextSet(in: container.mainContext).reply
                == "Barbell Bench Press, set 1 of 2 needs its numbers. Type them in Topset.")
        #expect(!set.isLogged)
    }

    @Test("says what to do with no workout, an empty one, or every set logged")
    func nothingToLog() throws {
        let none = QuickActions.logNextSet(in: container.mainContext)
        #expect(none.reply == "Start a workout first.")
        #expect(none.workout == nil)
        let workout = log.start()
        #expect(QuickActions.logNextSet(in: container.mainContext).reply == "Add an exercise in Topset first.")
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        #expect(QuickActions.logNextSet(in: container.mainContext).reply == "Every set is logged. Finish in Topset.")
    }
}

extension QuickActionsTests {
    @Test("starts the last lift's full rest, over one already running, and skips it")
    func rests() throws {
        let workout = try workout()
        let now = Date.now
        _ = QuickActions.logNextSet(in: container.mainContext, now: now)
        log.adjustRest(of: workout, by: -90, now: now)
        #expect(QuickActions.startRest(in: container.mainContext, now: now).reply == "Rest 2:30.")
        #expect(workout.restEndsAt == now.addingTimeInterval(150))
        #expect(
            QuickActions.skipRest(in: container.mainContext).reply
                == "Next: Barbell Bench Press, set 2 of 2: 185 × 8.")
        #expect(workout.restEndsAt == nil)
    }

    @Test("a superset rests for its round, whichever of its lifts was last")
    func supersetRest() throws {
        let workout = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 75)
        let first = try #require(press.orderedSets.first)
        log.update(first, loadLb: 300, reps: 10)
        log.log(first, via: .row, restSeconds: 0)
        #expect(QuickActions.startRest(in: container.mainContext).reply == "Rest 1:15.")
    }
}
