import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Late heart rate on a saved run")
struct WorkoutLogLateHeartTests {
    let container: ModelContainer
    let log: WorkoutLog
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func entry(bpm: Int? = nil, detail: Bool = true, source: String? = nil, daysAgo: Double = 0) -> RunEntry {
        RunEntry(
            exerciseID: RunExercises.treadmillWalk, startedAt: start.addingTimeInterval(-daysAgo * 86_400), metres: 800,
            seconds: 600,
            detail: detail
                ? RunDetailRecord(
                    avgBpm: bpm, maxBpm: bpm, elevationGainM: nil, steps: 1000,
                    splits: [.init(meters: 800, seconds: 600, avgBpm: nil)]) : nil,
            health: source.map { (id: $0, source: $0) })
    }

    @Test("waits on runs with no heart rate, another app's too, or one still filling in")
    func awaiting() throws {
        let bare = try #require(log.logRun(entry()))
        let live = try #require(log.logRun(entry(bpm: 110)))
        log.logRun(entry(detail: false))
        let strava = try #require(log.logRun(entry(source: "Strava")))
        log.logRun(entry(daysAgo: 8))
        let since = start.addingTimeInterval(-7 * 86_400)
        #expect(Set(log.runsAwaitingHeart(since: since, late: [:]).map(\.workoutID)) == [bare.id, strava.id])
        #expect(
            Set(log.runsAwaitingHeart(since: since, late: [live.id: 1]).map(\.workoutID)) == [
                bare.id, live.id, strava.id,
            ])
    }

    @Test("late readings fill the run and its splits, and keep its steps")
    func adds() throws {
        let workout = try #require(log.logRun(entry()))
        let beats = [RunSplitter.Beat(at: 60, bpm: 100), RunSplitter.Beat(at: 300, bpm: 120)]
        let heart = try #require(LateHeart(beats: beats, seconds: 600, splits: [600]))
        #expect(log.addHeart(heart, toRun: workout.id))
        let run = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(run.avgBpm == 110)
        #expect(run.maxBpm == 120)
        #expect(run.splits.first?.bpm == 110)
        #expect(run.detail?.steps == 1000)
        #expect(!log.addHeart(heart, toRun: "gone"))
    }
}
