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

    @Test("the dock logs the first set not yet logged")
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

    @Test("the dock figure reads load × reps, with a dash for a blank")
    func figure() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let set = try #require(log.add(bench, to: workout, for: nil).orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "185 × 8")
        log.update(set, loadLb: nil, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "– × 8")
    }
}
