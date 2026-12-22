import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Run query")
struct RunQueryTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("runs read newest first with their pace, and lifts are left out")
    func newestFirst() throws {
        let older = Date(timeIntervalSince1970: 1_800_000_000)
        let newer = older.addingTimeInterval(86_400)
        log.logRun(RunEntry(exerciseID: RunExercises.outdoor, startedAt: older, metres: 1609.344, seconds: 540))
        let latest = try #require(
            log.logRun(RunEntry(exerciseID: RunExercises.treadmill, startedAt: newer, metres: 3218.688, seconds: 1020)))
        let workout = log.start()
        _ = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)

        let runs = RunQuery.runs(in: container.mainContext)
        #expect(runs.map(\.metres) == [3218.688, 1609.344])
        #expect(runs.first?.workoutID == latest.id)
        #expect(runs.first?.pace(.mi) == 510)
        #expect(RunQuery.run(latest.id, in: container.mainContext)?.seconds == 1020)
    }

    @Test("a run is known by the moment it started, whichever kind it was")
    func hasRun() {
        let start = Date(timeIntervalSince1970: 1_800_000_000.25)
        #expect(!RunQuery.hasRun(startedAt: start, in: container.mainContext))
        log.logRun(RunEntry(exerciseID: RunExercises.walk, startedAt: start, metres: 900, seconds: 600))
        #expect(RunQuery.hasRun(startedAt: start, in: container.mainContext))
        #expect(!RunQuery.hasRun(startedAt: start.addingTimeInterval(5), in: container.mainContext))
    }
}
