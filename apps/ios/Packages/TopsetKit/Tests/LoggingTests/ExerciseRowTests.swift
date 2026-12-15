import CoreGraphics
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Swiping between lifts")
struct ExerciseRowTests {
    @Test("the strip ticks working sets only, never warm-ups")
    func workingSetsOnly() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let exercise = try #require(Catalog.exercise("barbell-bench-press"))
        let lift = log.add(exercise, to: log.start(), for: nil)
        let sets = lift.orderedSets
        try #require(sets.count >= 2)
        log.setType(sets[0], .warmup)
        let row = ExerciseRow(id: lift.id, index: 0, entries: [.init(exercise: lift, sets: lift.orderedSets)])
        #expect(row.workingSets.count == sets.count - 1)
        #expect(!row.workingSets.contains { $0.type == .warmup })
    }

    @Test("a lift is done once its working sets are, whatever its warm-ups")
    func doneByWorkingSets() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let exercise = try #require(Catalog.exercise("barbell-bench-press"))
        let lift = log.add(exercise, to: log.start(), for: nil)
        log.addSet(to: lift, warmup: true)
        func row() -> ExerciseRow {
            ExerciseRow(id: lift.id, index: 0, entries: [.init(exercise: lift, sets: lift.orderedSets)])
        }
        #expect(!row().isDone)
        for set in lift.orderedSets where set.type != .warmup { log.log(set, via: .row, restSeconds: 0) }
        #expect(row().isDone)
        #expect(lift.orderedSets.contains { $0.type == .warmup && !$0.isLogged })
    }

    @Test("a sideways swipe goes to the next lift leftward and the one before rightward")
    func swipeStep() {
        #expect(ExerciseRow.swipeStep(CGSize(width: -80, height: 10)) == 1)
        #expect(ExerciseRow.swipeStep(CGSize(width: 90, height: -20)) == -1)
    }

    @Test("a scroll or a short drag is no swipe")
    func notASwipe() {
        #expect(ExerciseRow.swipeStep(CGSize(width: -30, height: 0)) == nil)
        #expect(ExerciseRow.swipeStep(CGSize(width: -80, height: 70)) == nil)
        #expect(ExerciseRow.swipeStep(CGSize(width: 5, height: 300)) == nil)
    }

    @Test("the neighbour stops at the first and the last lift")
    func neighbour() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: 1)?.id == "b")
        #expect(ExerciseRow.neighbour(of: "b", in: rows, step: -1)?.id == "a")
        #expect(ExerciseRow.neighbour(of: "c", in: rows, step: 1) == nil)
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: -1) == nil)
        #expect(ExerciseRow.neighbour(of: nil, in: rows, step: 1) == nil)
    }

    @Test("a dragged lift takes the place of the tile it passes over")
    func dropPlace() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        // Dragged right onto the next tile: lands after it, so it really moves.
        #expect(ExerciseRow.dropPlace(of: "a", onto: "b", in: rows)??.id == "c")
        // Onto the last tile: the end of the workout.
        #expect(ExerciseRow.dropPlace(of: "a", onto: "c", in: rows).map { $0 == nil } == true)
        // Dragged left: lands before the tile.
        #expect(ExerciseRow.dropPlace(of: "c", onto: "a", in: rows)??.id == "a")
        #expect(ExerciseRow.dropPlace(of: "c", onto: "b", in: rows)??.id == "b")
        // Onto itself, or a lift that's gone: no move.
        #expect(ExerciseRow.dropPlace(of: "b", onto: "b", in: rows) == nil)
        #expect(ExerciseRow.dropPlace(of: "x", onto: "b", in: rows) == nil)
    }
}
