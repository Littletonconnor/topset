import Activities
import Foundation
import Health
import SwiftData
import Testing
import Training
import WatchSync

@testable import AppFeature
@testable import Store

@MainActor
@Suite("The phone's end of the Watch")
struct WatchLinkTests {
    let container: ModelContainer
    let router = NotificationRouter()

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .strength, experience: .new
        )
    }

    private func link(_ sync: SyncService? = nil) throws -> WatchLink {
        let defaults = try #require(UserDefaults(suiteName: "watch-link-\(UUID().uuidString)"))
        return WatchLink(
            container: container, sync: sync ?? SyncService(container: container),
            health: HealthService(container: container, defaults: defaults), router: router, defaults: defaults)
    }

    @Test("Start on the Watch starts the workout and opens it here")
    func starts() async throws {
        let link = try link()
        #expect(link.state().workout == nil)
        await link.take(WatchBatch(watch: "w", commands: [], startedAt: .now))
        #expect(link.state().workout != nil)
        #expect(link.state().countsRepsLeft)
        #expect(router.link == .workout)
    }

    @Test("each command is taken once, and the Watch is told")
    func once() async throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(name: "Upper A")
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.update(set, loadLb: 95, reps: 8) }
        let link = try link()
        var wrist = WristLog(watch: "w")
        wrist.take(link.state())
        let row = try #require(wrist.workout?.next)
        wrist.log(row, figure: row.figure)
        let batch = wrist.batch
        await link.take(batch)
        #expect(link.state().received["w"] == 1)
        wrist.take(link.state())
        #expect(wrist.pending.isEmpty)
        // Taken back on the phone, then delivered again: it stays taken back.
        log.unlog(try #require(bench.orderedSets.first))
        await link.take(batch)
        #expect(!bench.sets.contains { $0.isLogged })
    }

    @Test("Finish on the Watch finishes here and says the workout's screen can go")
    func finishes() async throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(name: "Upper A")
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.update(set, loadLb: 95, reps: 8) }
        let link = try link()
        var wrist = WristLog(watch: "w")
        wrist.take(link.state())
        let row = try #require(wrist.workout?.next)
        wrist.log(row, figure: row.figure)
        wrist.finish()
        await link.take(wrist.batch)
        #expect(link.finishes == 1)
        #expect(log.activeWorkout() == nil)
        wrist.take(link.state())
        #expect(wrist.summary?.workoutID == workout.id)
        #expect(wrist.workout == nil)
    }

    @Test("Finish on still running saves the sets done, ending with the last, and leaves an empty workout alone")
    func finishesLeftRunning() async throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(name: "Upper A")
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.update(set, loadLb: 95, reps: 8) }
        let link = try link()
        await link.finishLeftRunning(workout.id)
        #expect(workout.status == .inProgress)
        #expect(link.finishes == 0)
        let done = Date.now
        log.log(try #require(bench.orderedSets.first), via: .row, restSeconds: 0, at: done)
        await link.finishLeftRunning(workout.id, at: done.addingTimeInterval(4 * 3600))
        #expect(workout.status == .completed)
        #expect(workout.endedAt == done)
        #expect(bench.sets.count == 1)
        #expect(link.finishes == 1)
        await link.finishLeftRunning(workout.id)
        #expect(link.finishes == 1)
    }

    @Test("sets done out of reach wait on the Watch while the phone has nowhere to put them")
    func waits() async throws {
        let log = WorkoutLog(context: container.mainContext)
        let bench = log.add(
            try #require(Catalog.exercise("barbell-bench-press")), to: log.start(name: "Upper A"), for: nil)
        for set in bench.orderedSets { log.update(set, loadLb: 95, reps: 8) }
        var wrist = WristLog(watch: "w")
        wrist.take(try link().state())
        let row = try #require(wrist.workout?.next)
        wrist.log(row, figure: row.figure)

        // Signed out before the Watch was back in reach.
        Profile(context: container.mainContext).deleteEverything()
        let signedOut = try link()
        await signedOut.take(wrist.batch)
        wrist.take(signedOut.state())
        #expect(wrist.pending.count == 1)

        // Signed in again, with the workout still on its way back.
        Profile(context: container.mainContext).create(name: "Sam", account: .none)
        let sync = SyncService(container: container)
        sync.restoredSoFar = 0
        let restoring = try link(sync)
        await restoring.take(wrist.batch)
        #expect(restoring.state().received["w"] == nil)
        sync.restoredSoFar = nil
        await restoring.take(wrist.batch)
        #expect(restoring.state().received["w"] == 1)
    }
}
