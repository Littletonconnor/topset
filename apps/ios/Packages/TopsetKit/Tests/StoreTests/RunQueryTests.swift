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

    @Test("one kind of cardio reads only its own, newest first")
    func oneKind() async throws {
        let start = Date.now.addingTimeInterval(-86_400)
        for (hours, metres) in [(0.0, 4000.0), (3, 4200)] {
            log.logRun(
                RunEntry(
                    exerciseID: "rowing-machine", startedAt: start.addingTimeInterval(hours * 3600), metres: metres,
                    seconds: 1200))
        }
        log.logRun(RunEntry(exerciseID: "spin-bike", startedAt: start, metres: 0, seconds: 2700))
        try container.mainContext.save()
        #expect(await RunQuery.loadCardio(of: "rowing-machine", from: container).map(\.metres) == [4200, 4000])
    }

    @Test("all cardio reads runs, classes and a row inside a workout, and no lifts")
    func everyKind() throws {
        let start = Date.now.addingTimeInterval(-86_400)
        log.logRun(RunEntry(exerciseID: RunExercises.outdoor, startedAt: start, metres: 5000, seconds: 1500))
        log.logRun(
            RunEntry(exerciseID: "hiit-class", startedAt: start.addingTimeInterval(7200), metres: 0, seconds: 1800))
        let workout = log.start()
        let rower = log.add(try #require(Catalog.exercise("rowing-machine")), to: workout, for: nil)
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let piece = try #require(rower.orderedSets.first)
        log.measure(piece, durationS: 600, distanceM: 2000)
        log.log(piece, via: .row, restSeconds: 0)
        let press = try #require(bench.orderedSets.first)
        log.log(press, via: .row, restSeconds: 0)
        _ = log.finish(workout)

        let cardio = RunQuery.cardio(in: container.mainContext)
        #expect(cardio.map(\.exerciseID) == ["rowing-machine", "hiit-class", RunExercises.outdoor])
        #expect(cardio.map(\.metres) == [2000, 0, 5000])
        #expect(cardio.map(\.family) == [.other, .other, .run])
        #expect(RunQuery.runs(in: container.mainContext).count == 1)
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
