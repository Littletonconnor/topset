import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log")
struct WorkoutLogTests {
    let container: ModelContainer
    let log: WorkoutLog
    let bench: CatalogExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        bench = try #require(Catalog.exercise("barbell-bench-press"))
    }

    @Test("there is only ever one workout running")
    func oneWorkout() {
        let first = log.start()
        let second = log.start()
        #expect(first.id == second.id)
        #expect(log.activeWorkout()?.id == first.id)
    }

    @Test("a new exercise gets three planned sets in the goal's range")
    func plannedSets() {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        #expect(entry.orderedSets.count == 3)
        #expect(entry.orderedSets.allSatisfy { !$0.isLogged && $0.type == .working })
        #expect(entry.repRange == Bounds(min: 8, max: 12))
    }

    @Test("logging a set saves it and starts the rest timer")
    func logSet() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .dock, restSeconds: 150, at: Date(timeIntervalSince1970: 1000))
        #expect(set.isLogged)
        #expect(set.editCount == 0)
        #expect(workout.restEndsAt == Date(timeIntervalSince1970: 1150))
    }

    @Test("finishing drops unlogged rows and plans next time")
    func finish() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 185, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        log.addSet(to: entry)
        let result = try #require(log.finish(workout))
        #expect(workout.status == .completed)
        #expect(entry.sets.filter(\.isLogged).count == 3)
        #expect(result.figures.workingSets == 3)
        #expect(result.nextTimes.first?.loadLb == 190)
        #expect(result.nextTimes.first?.because == "Hit 12, 12, 12. Adding 5 lb.")
    }

    @Test("the next workout starts from the new target")
    func nextWorkout() throws {
        let first = log.start()
        let entry = log.add(bench, to: first, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 185, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        _ = log.finish(first)
        let second = log.start()
        let again = log.add(bench, to: second, for: nil)
        #expect(again.targetLoadLb == 190)
        #expect(again.orderedSets.allSatisfy { $0.loadLb == 190 && $0.reps == 8 })
        #expect(again.lastTime == "185 × 12, 12, 12")
    }

    @Test("finishing with nothing logged discards the workout")
    func emptyFinish() {
        let workout = log.start()
        log.add(bench, to: workout, for: nil)
        #expect(log.finish(workout) == nil)
        #expect(log.activeWorkout() == nil)
    }

    @Test("a warm-up goes before the working sets")
    func warmup() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 185, reps: 8) }
        log.addSet(to: entry, warmup: true)
        let first = try #require(entry.orderedSets.first)
        #expect(first.type == .warmup)
        #expect(first.loadLb == 110)
    }
}
