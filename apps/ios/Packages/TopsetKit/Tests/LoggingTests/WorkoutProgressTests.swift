import Foundation
import Store
import SwiftData
import Testing

@testable import Logging

@MainActor
@Suite("Workout progress")
struct WorkoutProgressTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("the current set is the first not yet logged")
    func current() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.log(first, via: .row, restSeconds: 90)

        let progress = WorkoutProgress(workout)
        #expect(progress.loggedCount == 1)
        #expect(progress.totalCount == 3)
        #expect(progress.current?.id == entry.orderedSets[1].id)
    }

    @Test("warm-ups are labelled W and working sets count from 1")
    func labels() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        log.addSet(to: entry, warmup: true)
        let sets = entry.orderedSets
        #expect(sets.map { WorkoutProgress.label(of: $0, in: sets) } == ["W", "1", "2", "3"])
    }

    @Test("a set's figure reads load × reps, or just reps before it has a weight")
    func figure() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let set = try #require(log.add(bench, to: workout, for: nil).orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "185 × 8")
        log.update(set, loadLb: nil, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "8 reps")
    }

    @Test("the next set's exercise opens, and the next open lift skips finished ones")
    func pages() throws {
        let workout = log.start()
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }

        let progress = WorkoutProgress(workout)
        #expect(progress.opening == squat.id)
        #expect(progress.liftNumber == 1)
        #expect(progress.entry(bench.id)?.isDone == true)
        #expect(progress.nextOpen(after: squat.id)?.exercise.id == row.id)
        #expect(progress.nextOpen(after: row.id)?.exercise.id == squat.id)
        #expect(progress.nextOpen(after: nil)?.exercise.id == squat.id)
    }

    @Test("with every set logged nothing opens")
    func allDone() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        let progress = WorkoutProgress(workout)
        #expect(progress.opening == nil)
        #expect(progress.liftNumber == nil)
        #expect(progress.nextOpen(after: bench.id) == nil)
    }
}
