import Foundation
import Testing

@testable import Health

@Suite("Live workout session")
@MainActor
struct LiveWorkoutSessionTests {
    @Test("no workout running starts nothing and touches no HealthKit")
    func noWorkout() {
        let session = LiveWorkoutSession()
        session.follow(workoutID: nil, startedAt: nil, wanted: true)
        #expect(!session.isRunning)
    }

    @Test("a lifter who turned the sound off gets no session")
    func notWanted() async {
        let session = LiveWorkoutSession()
        session.follow(workoutID: "wk_1", startedAt: .now, wanted: false)
        await Task.yield()
        #expect(!session.isRunning)
    }

    @Test("follow returns before any session starts, so launch isn't held up")
    func deferred() {
        let session = LiveWorkoutSession()
        session.follow(workoutID: "wk_1", startedAt: .now, wanted: true)
        #expect(!session.isRunning)
        session.end()
    }
}
