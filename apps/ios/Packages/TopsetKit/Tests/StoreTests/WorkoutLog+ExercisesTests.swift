import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: exercise menu")
struct WorkoutLogExercisesTests {
    let container: ModelContainer
    let log: WorkoutLog
    let bench: CatalogExercise
    let row: CatalogExercise
    let incline: CatalogExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        bench = try #require(Catalog.exercise("barbell-bench-press"))
        row = try #require(Catalog.exercise("barbell-row"))
        incline = try #require(Catalog.exercise("incline-dumbbell-bench-press"))
    }

    private func logFirst(_ entry: WorkoutExercise) throws {
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .row, restSeconds: 0)
    }

    @Test("move swaps an exercise with its neighbour and ignores the ends")
    func move() {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        let second = log.add(row, to: workout, for: nil)
        log.move(second, by: -1)
        #expect(workout.orderedExercises.map(\.id) == [second.id, first.id])
        log.move(second, by: -1)
        #expect(workout.orderedExercises.map(\.id) == [second.id, first.id])
    }

    @Test("swap with nothing logged replaces the exercise in place")
    func swapFresh() throws {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        let second = log.add(row, to: workout, for: nil)
        let added = try #require(log.swap(first, for: incline, athlete: nil))
        #expect(workout.orderedExercises.map(\.id) == [added.id, second.id])
        #expect(added.exerciseID == incline.id)
        #expect(added.orderedSets.count == 3)
    }

    @Test("swap keeps logged sets under the old lift and moves the rest")
    func swapStarted() throws {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        try logFirst(first)
        let added = try #require(log.swap(first, for: incline, athlete: nil))
        #expect(workout.orderedExercises.map(\.id) == [first.id, added.id])
        #expect(first.sets.count == 1)
        let allLogged = first.sets.allSatisfy(\.isLogged)
        #expect(allLogged)
        #expect(added.orderedSets.count == 2)
    }

    @Test("swap of a finished lift does nothing, so no empty set appears")
    func swapFinished() throws {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        for set in first.orderedSets {
            log.update(set, loadLb: 185, reps: 8)
            log.log(set, via: .row, restSeconds: 0)
        }
        #expect(log.swap(first, for: incline, athlete: nil) == nil)
        #expect(workout.orderedExercises.map(\.id) == [first.id])
        #expect(WorkoutLog.setsLeft(in: workout) == 0)
    }

    @Test("swap to the same lift does nothing")
    func swapSame() {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        #expect(log.swap(first, for: bench, athlete: nil) == nil)
        #expect(workout.exercises.count == 1)
    }

    @Test("skip keeps logged sets, or removes an untouched exercise")
    func skip() throws {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        let second = log.add(row, to: workout, for: nil)
        try logFirst(first)
        log.skip(first)
        log.skip(second)
        #expect(workout.orderedExercises.map(\.id) == [first.id])
        #expect(first.sets.count == 1)
        #expect(first.plannedSets == 1)
        #expect(WorkoutLog.setsLeft(in: workout) == 0)
    }

    @Test("a note is trimmed, and an empty one clears it")
    func note() {
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        log.saveNote("  Left shoulder  ", on: first)
        #expect(first.note == "Left shoulder")
        log.saveNote("   ", on: first)
        #expect(first.note == nil)
    }

    @Test("Show every time pins the note to the exercise and queues the profile; off unpins it")
    func pinnedNote() {
        let context = container.mainContext
        let athlete = Athlete(
            displayName: "Connor", email: nil, appleUserID: nil, signIn: .email, goal: .muscle, experience: .new)
        context.insert(athlete)
        let workout = log.start()
        let first = log.add(bench, to: workout, for: nil)
        log.saveNote("Hooks on 9", everyTime: true, on: first, editingPin: false)
        #expect(athlete.pinnedNote(for: bench.id) == "Hooks on 9")
        #expect(first.note == nil)
        let queued = ((try? context.fetch(FetchDescriptor<OutboxEntry>())) ?? []).map(\.kind)
        #expect(queued.contains(.putProfile))
        log.saveNote("Hooks on 9", everyTime: false, on: first, editingPin: true)
        #expect(athlete.pinnedNote(for: bench.id) == nil)
        #expect(first.note == "Hooks on 9")
    }
}
