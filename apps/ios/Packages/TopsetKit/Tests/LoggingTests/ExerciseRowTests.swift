import Foundation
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

    @Test("the page asks about the doubtful set logged last, whatever its place, and about none once it is settled")
    func askedAbout() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let lift = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        let sets = lift.orderedSets
        try #require(sets.count >= 2)
        let row = ExerciseRow(id: lift.id, index: 0, entries: [.init(exercise: lift, sets: sets)])
        #expect(row.askedAbout == nil)
        for (set, minutes) in [(sets[1], 1.0), (sets[0], 5.0)] {
            set.completedAt = Date(timeIntervalSince1970: minutes * 60)
            set.loadInDoubt = true
        }
        #expect(row.askedAbout?.id == sets[0].id)
        sets[0].loadInDoubt = false
        #expect(row.askedAbout?.id == sets[1].id)
        sets[1].loadInDoubt = false
        #expect(row.askedAbout == nil)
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

    @Test("the neighbour stops at the first and the last lift")
    func neighbour() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: 1)?.id == "b")
        #expect(ExerciseRow.neighbour(of: "b", in: rows, step: -1)?.id == "a")
        #expect(ExerciseRow.neighbour(of: "c", in: rows, step: 1) == nil)
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: -1) == nil)
        #expect(ExerciseRow.neighbour(of: nil, in: rows, step: 1) == nil)
    }

    @Test("only the lift right before or after is a neighbour, so the pager slides there and jumps further")
    func isNeighbour() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        #expect(ExerciseRow.isNeighbour("b", of: "a", in: rows))
        #expect(ExerciseRow.isNeighbour("a", of: "b", in: rows))
        #expect(!ExerciseRow.isNeighbour("c", of: "a", in: rows))
        #expect(!ExerciseRow.isNeighbour("a", of: nil, in: rows))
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

    @Test("a lift dragged to another place makes the pager find its page again; adding or removing one doesn't")
    func isReorder() {
        #expect(ExerciseRow.isReorder(from: ["a", "b", "c"], to: ["b", "c", "a"]))
        #expect(!ExerciseRow.isReorder(from: ["a", "b", "c"], to: ["a", "b", "c"]))
        #expect(!ExerciseRow.isReorder(from: ["a", "b"], to: ["a", "b", "c"]))
        #expect(!ExerciseRow.isReorder(from: ["a", "b", "c"], to: ["a", "c"]))
        #expect(!ExerciseRow.isReorder(from: ["a", "b"], to: ["a", "d"]))
    }

    @Test("dragging the first lift away and back keeps every row on its own lift")
    func dragFirstLiftAway() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let ids = ["back-squat", "barbell-bench-press", "deadlift"]
        let lifts = try ids.map { id in log.add(try #require(Catalog.exercise(id)), to: workout, for: nil) }
        func rows() -> [ExerciseRow] { ExerciseRow.rows(WorkoutProgress(workout).blocks) }
        let before = rows().map(\.id)
        // Held and dragged right over the other two tiles, then back to the front.
        log.place(lifts[0], before: lifts[2], wholeSuperset: true)
        log.place(lifts[0], before: nil, wholeSuperset: true)
        #expect(rows().map(\.id) == [lifts[1].id, lifts[2].id, lifts[0].id])
        #expect(ExerciseRow.isReorder(from: before, to: rows().map(\.id)))
        log.place(lifts[0], before: lifts[1], wholeSuperset: true)
        let after = rows()
        #expect(after.map(\.id) == before)
        for row in after {
            let entry = try #require(row.entries.first)
            #expect(entry.exercise.id == row.id)
            #expect(entry.sets.allSatisfy { $0.exercise?.id == row.id })
        }
        #expect(after.first?.entries.first?.exercise.exerciseID == "back-squat")
    }

    @Test("a workout opens on the lift with the next set, the strip's ring and the page together")
    func shownAtStart() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        // Nothing opened yet: the lift with the next set, never the last lift.
        #expect(ExerciseRow.shown(open: nil, opening: "a", in: rows)?.id == "a")
        // The lifter's own pick wins over the next set.
        #expect(ExerciseRow.shown(open: "b", opening: "a", in: rows)?.id == "b")
        // Every set done: the last lift.
        #expect(ExerciseRow.shown(open: nil, opening: nil, in: rows)?.id == "c")
    }
}
