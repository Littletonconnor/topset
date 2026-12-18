import Foundation
import Store
import SwiftData
import Testing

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
