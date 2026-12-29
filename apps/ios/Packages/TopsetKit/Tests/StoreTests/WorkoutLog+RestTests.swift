import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("The rest timer between sets")
struct WorkoutLogRestTests {
    let container: ModelContainer
    let log: WorkoutLog
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func resting(left: TimeInterval, of total: Int) -> Workout {
        let workout = log.start()
        workout.restEndsAt = now.addingTimeInterval(left)
        workout.restTotalSeconds = total
        return workout
    }

    @Test("a preset sets the time left to itself, from now")
    func preset() {
        let workout = resting(left: 56, of: 120)
        log.restartRest(of: workout, seconds: 60, now: now)
        #expect(workout.restEndsAt == now.addingTimeInterval(60))
        #expect(workout.restTotalSeconds == 60)
        log.restartRest(of: workout, seconds: 120, now: now.addingTimeInterval(10))
        #expect(workout.restEndsAt == now.addingTimeInterval(130))
        #expect(workout.restTotalSeconds == 120)
    }

    @Test("a preset starts nothing when no rest is running")
    func noRest() {
        let workout = log.start()
        log.restartRest(of: workout, seconds: 90, now: now)
        #expect(workout.restEndsAt == nil)
    }

    @Test("a rest asked for by name starts with none running, and starts over with one")
    func startRest() {
        let workout = log.start()
        log.startRest(of: workout, seconds: 90, now: now)
        #expect(workout.restEndsAt == now.addingTimeInterval(90))
        log.startRest(of: workout, seconds: 150, now: now.addingTimeInterval(30))
        #expect(workout.restEndsAt == now.addingTimeInterval(180))
        #expect(workout.restTotalSeconds == 150)
    }

    @Test("±15 moves the end and the length, never below now")
    func nudge() {
        let workout = resting(left: 10, of: 120)
        log.adjustRest(of: workout, by: 15, now: now)
        #expect(workout.restEndsAt == now.addingTimeInterval(25))
        #expect(workout.restTotalSeconds == 135)
        log.adjustRest(of: workout, by: -30, now: now)
        #expect(workout.restEndsAt == now)
    }
}

extension WorkoutLogRestTests {
    @Test("a rest picked in the timer stays for the lift, or for its superset's rounds, never from a warm-up")
    func keepRest() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.addSet(to: bench, warmup: true)
        log.keepRest(60, after: bench.orderedSets.first)
        #expect(bench.restSeconds == nil)
        #expect(bench.orderedSets.allSatisfy { log.keepsRest(after: $0) == ($0.type != .warmup) })
        log.keepRest(180, after: bench.orderedSets.last)
        #expect(bench.restSeconds == 180)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 90)
        log.keepRest(120, after: curl.orderedSets.first)
        #expect([press, curl].map(\.supersetRestSeconds) == [120, 120])
    }
}
