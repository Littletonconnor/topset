import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Cardio filled in from its recording")
struct WorkoutLogAbsorbTests {
    let container: ModelContainer
    let log: WorkoutLog
    /// Noon UTC, where the server puts a workout an AI logs.
    let noon = Date(timeIntervalSince1970: 1_800_014_400)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func recording(_ start: Date) -> RunEntry {
        RunEntry(
            exerciseID: "spin-bike", startedAt: start, metres: 0, seconds: 2760,
            detail: RunDetailRecord(
                avgBpm: 148, maxBpm: 171, elevationGainM: nil, zoneSeconds: [60, 300, 900, 900, 300], splits: []),
            health: (id: "health-1", source: "Google Health"))
    }

    @Test("keeps the time and distance the lifter gave, and takes the start and heart rate")
    func loggedByAI() throws {
        let workout = try #require(
            log.logRun(RunEntry(exerciseID: "spin-bike", startedAt: noon, metres: 14_484, seconds: 2415)))
        let run = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(run.isTimeAssumed && run.isLoose)
        let start = noon.addingTimeInterval(9.2 * 3600)
        #expect(log.absorb(recording(start), into: run, movesStart: true))
        let filled = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(filled.startedAt == start)
        #expect(filled.metres == 14_484 && filled.seconds == 2415)
        #expect(filled.avgBpm == 148 && filled.maxBpm == 171)
        #expect(!filled.isLoose)
        #expect(filled.source == nil)
        #expect(workout.healthWorkoutID == "health-1")
        #expect(log.workoutsAwaitingHealth(since: noon).isEmpty)
    }

    @Test("heart rate the lifter gave stays, and a second pass changes nothing")
    func ownNumbersStay() throws {
        let own = RunDetailRecord(avgBpm: 140, maxBpm: nil, elevationGainM: nil, effort: "hard", splits: [])
        let workout = try #require(
            log.logRun(
                RunEntry(
                    exerciseID: "spin-bike", startedAt: noon.addingTimeInterval(60), metres: 0, seconds: 2700,
                    detail: own)))
        let run = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(run.isLoose)
        #expect(log.absorb(recording(run.startedAt), into: run, movesStart: false))
        let filled = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(filled.avgBpm == 140 && filled.maxBpm == 171)
        #expect(filled.effort == .hard)
        #expect(!filled.isLoose)
        #expect(!log.absorb(recording(run.startedAt), into: filled, movesStart: false))
    }

    @Test("one logged by an AI never takes heart rate from its made-up hour")
    func assumedHourIsNotRead() throws {
        let detail = RunDetailRecord(avgBpm: nil, maxBpm: nil, elevationGainM: nil, effort: "hard", splits: [])
        log.logRun(RunEntry(exerciseID: "spin-bike", startedAt: noon, metres: 0, seconds: 2700, detail: detail))
        #expect(log.runsAwaitingHeart(since: noon.addingTimeInterval(-86_400), late: [:]).isEmpty)
    }
}
