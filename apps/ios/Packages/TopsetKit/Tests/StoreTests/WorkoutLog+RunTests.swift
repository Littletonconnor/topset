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

    @Test("a spin class saves with only its time, and keeps how hard it was")
    func spinClass() throws {
        let entry = RunEntry(
            exerciseID: "spin-bike", startedAt: .now.addingTimeInterval(-3600), metres: 0, seconds: 2700)
        let workout = try #require(log.logRun(entry))
        #expect(workout.name == "Spin class")
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        #expect(set.durationS == 2700 && set.distanceM == nil)
        log.setEffort(.hard, on: workout, exerciseID: "spin-bike")
        let run = try #require(RunQuery.run(workout.id, in: container.mainContext))
        #expect(run.effort == .hard)
        #expect(RunQuery.effort(of: run, in: container.mainContext) == "hard")
        log.setEffort(nil, on: workout, exerciseID: "spin-bike")
        #expect(RunQuery.effort(of: run, in: container.mainContext) == nil)
    }

    @Test("lifting times are the workouts with a lift in them, one still going included")
    func liftingTimes() throws {
        log.logRun(
            RunEntry(exerciseID: "spin-bike", startedAt: .now.addingTimeInterval(-7200), metres: 0, seconds: 2700))
        let since = Date.now.addingTimeInterval(-86_400)
        #expect(log.liftingTimes(since: since, now: .now).isEmpty)
        let workout = log.start()
        _ = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let later = Date.now.addingTimeInterval(1800)
        #expect(log.liftingTimes(since: since, now: later).map(\.end) == [later])
    }

    @Test("a run from Apple Health keeps its id and app, so it comes in once")
    func healthRun() throws {
        let start = Date.now.addingTimeInterval(-7200)
        let detail = RunDetailRecord(
            avgBpm: 150, maxBpm: 171, elevationGainM: nil, steps: 1980,
            splits: [.init(meters: 1609.344, seconds: 520, avgBpm: 148)])
        let entry = RunEntry(
            exerciseID: RunExercises.outdoor, startedAt: start, metres: 1609.344, seconds: 520, detail: detail,
            health: (id: "health-1", source: "Strava"))
        let workout = try #require(log.logRun(entry))
        #expect(workout.healthSource == "Strava")
        #expect(workout.orderedExercises.first?.run?.avgBpm == 150)
        #expect(workout.orderedExercises.first?.run?.steps == 1980)
        #expect(log.healthRunIDs(since: start.addingTimeInterval(-60)) == ["health-1"])
    }
}

extension RunLogTests {
    @Test("saving a run stays inside its budget with 150 runs on the phone")
    func logRunBudget() throws {
        let limit = try Self.budget("log_run")
        let start = Date(timeIntervalSince1970: 1_780_000_000)
        for day in 0..<150 {
            log.logRun(
                RunEntry(
                    exerciseID: RunExercises.outdoor, startedAt: start.addingTimeInterval(Double(day) * 86_400),
                    metres: 5000, seconds: 1500))
        }
        let next = start.addingTimeInterval(151 * 86_400)
        func entry(_ index: Int) -> RunEntry {
            RunEntry(
                exerciseID: RunExercises.treadmill, startedAt: next.addingTimeInterval(Double(index) * 3600),
                metres: 3000, seconds: 900)
        }
        log.logRun(entry(0))
        let clock = ContinuousClock()
        let times = (1...5).map { index in clock.measure { log.logRun(entry(index)) } }
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "log_run took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/WorkoutLog+RunTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
