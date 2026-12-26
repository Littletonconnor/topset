import Activities
import Foundation
import Health
import Store
import SwiftData
import Testing
import Training
import WatchSync

@testable import AppFeature

@MainActor
@Suite("The phone's end of the Watch")
struct WatchLinkTests {
    let container: ModelContainer
    let router = NotificationRouter()

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .strength, experience: .new
        ).setupStep = nil
    }

    private func link() throws -> WatchLink {
        let defaults = try #require(UserDefaults(suiteName: "watch-link-\(UUID().uuidString)"))
        return WatchLink(
            container: container, sync: SyncService(container: container),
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
}
