import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A deleted row held onto")
struct PersistentModelGoneTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func bench() throws -> WorkoutExercise {
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 185, reps: 8) }
        return entry
    }

    @Test("a set reads as gone once deleted, and not before")
    func gone() throws {
        let set = try #require(try bench().orderedSets.last)
        #expect(!set.isGone)
        log.delete(set)
        #expect(set.isGone)
    }

    @Test("undoing a load change passes over a set deleted since")
    func undoLoads() throws {
        let entry = try bench()
        let kept = entry.orderedSets[1]
        let deleted = entry.orderedSets[2]
        let change = LoadChange(because: "Easier.", loadLb: 175, previous: [(deleted, 185), (kept, 185)])
        log.update(kept, loadLb: 175, reps: 8)
        log.update(deleted, loadLb: 175, reps: 8)
        log.delete(deleted)
        log.undo(change)
        #expect(kept.loadLb == 185)
    }

    @Test("putting a set back does nothing once its lift is out of the workout")
    func undoDelete() throws {
        let entry = try bench()
        let workout = try #require(entry.workout)
        let deleted = try #require(log.delete(entry.orderedSets[0]))
        log.remove(entry)
        log.restore(deleted)
        #expect(workout.exercises.isEmpty)
    }

    @Test("putting a superset back leaves out a lift removed since")
    func undoUngroup() throws {
        let entry = try bench()
        let workout = try #require(entry.workout)
        let row = log.add(try #require(Catalog.exercise("chest-supported-dumbbell-row")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([entry, row, curl], restSeconds: 90)
        let undo = log.ungroup(entry)
        log.remove(entry)
        log.arrangeSuperset(undo.lifts, restSeconds: undo.restSeconds)
        #expect(workout.blocks.map(\.count) == [2])
        #expect(row.supersetRestSeconds == 90 && curl.supersetRestSeconds == 90)
    }

    @Test("Undo after the workout finished puts no planned set in it, and a logged one goes back")
    func undoAfterFinish() throws {
        let entry = try bench()
        let workout = try #require(entry.workout)
        let sets = entry.orderedSets
        for set in sets.prefix(2) { log.log(set, via: .row, restSeconds: 0) }
        let planned = try #require(log.delete(sets[2]))
        let logged = try #require(log.delete(sets[1]))
        _ = log.finish(workout)
        log.restore(planned)
        log.restore(logged)
        #expect(entry.orderedSets.map(\.isLogged) == [true, true])
    }

    @Test("a lighter day is over once its lift is out of the workout")
    func lighterDay() throws {
        let entry = try bench()
        log.log(entry.orderedSets[0], via: .row, restSeconds: 0)
        let day = LighterDay(because: "Heavier than usual.", loadLb: 175, from: 185, exercise: entry)
        #expect(day.isOpen)
        log.remove(entry)
        #expect(!day.isOpen)
        #expect(log.take(day) == nil)
    }
}
