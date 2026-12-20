import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Run log")
struct RunLogTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a typed run saves as a finished workout of one set with its distance and time")
    func typedRun() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let entry = RunEntry(exerciseID: RunExercises.outdoor, startedAt: start, metres: 5000, seconds: 1500)
        let workout = try #require(log.logRun(entry))
        #expect(workout.status == .completed)
        let row = try #require(workout.orderedExercises.first)
        #expect(row.exerciseID == RunExercises.outdoor)
        let set = try #require(row.orderedSets.first)
        #expect(set.isLogged)
        #expect(set.distanceM == 5000)
        #expect(set.durationS == 1500)
        #expect(log.activeWorkout() == nil)
    }

    @Test("a run with no time or no distance saves nothing")
    func incomplete() {
        let none = RunEntry(exerciseID: RunExercises.outdoor, startedAt: .now, metres: 0, seconds: 600)
        #expect(log.logRun(none) == nil)
        let timeless = RunEntry(exerciseID: RunExercises.treadmill, startedAt: .now, metres: 3000, seconds: 0)
        #expect(log.logRun(timeless) == nil)
    }

    @Test("a run from Apple Health keeps its id and app, so it comes in once")
    func healthRun() throws {
        let start = Date.now.addingTimeInterval(-7200)
        let detail = RunDetailRecord(
            avgBpm: 150, maxBpm: 171, elevationGainM: nil,
            splits: [.init(meters: 1609.344, seconds: 520, avgBpm: 148)])
        let entry = RunEntry(
            exerciseID: RunExercises.outdoor, startedAt: start, metres: 1609.344, seconds: 520, detail: detail,
            health: (id: "health-1", source: "Strava"))
        let workout = try #require(log.logRun(entry))
        #expect(workout.healthSource == "Strava")
        #expect(workout.orderedExercises.first?.run?.avgBpm == 150)
        #expect(log.healthRunIDs(since: start.addingTimeInterval(-60)) == ["health-1"])
    }
}
