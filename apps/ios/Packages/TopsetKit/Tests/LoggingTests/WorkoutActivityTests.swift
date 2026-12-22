import Activities
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Workout Live Activity")
struct WorkoutActivityTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("shows the next set, the count and the rest timer")
    func state() throws {
        let workout = log.start(name: "Push A")
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.log(first, via: .dock, restSeconds: 150)
        let state = WorkoutActivity.state(of: workout)
        #expect(state.name == "Push A")
        #expect(state.setsDone == 1)
        #expect(state.setsTotal == entry.orderedSets.count)
        let next = try #require(state.next)
        #expect(next.exercise == "Barbell Bench Press")
        #expect(next.exerciseID == "barbell-bench-press")
        #expect(next.number == 2)
        #expect(next.count == entry.orderedSets.filter { $0.type != .warmup }.count)
        #expect(state.finished == nil)
        #expect(state.restSeconds == 150)
        #expect(state.restEndsAt != nil)
    }

    @Test("has nothing next once every set is logged")
    func allDone() throws {
        let workout = log.start(name: "Push A")
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in entry.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        #expect(WorkoutActivity.state(of: workout).next == nil)
    }

    @Test("says the last exercise is done when the next set opens another")
    func finishedExercise() throws {
        let workout = log.start(name: "Pull")
        let deadlift = log.add(try #require(Catalog.exercise("deadlift")), to: workout, for: nil)
        _ = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        for set in deadlift.orderedSets {
            set.loadLb = 315
            set.reps = 5
            log.log(set, via: .row, restSeconds: 0)
        }
        let state = WorkoutActivity.state(of: workout)
        #expect(state.finished == "Deadlift done · top set 315 × 5")
        #expect(state.next?.exerciseID == "barbell-row")
    }

    @Test("follows the lift being worked on when lifts go out of order")
    func outOfOrder() throws {
        let workout = log.start(name: "Push")
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        log.addSet(to: row, warmup: true)
        let press = log.add(try #require(Catalog.exercise("overhead-press")), to: workout, for: nil)
        let start = Date(timeIntervalSince1970: 1_000_000)
        log.log(press.orderedSets[0], via: .row, restSeconds: 150, at: start)
        log.log(press.orderedSets[1], via: .row, restSeconds: 150, at: start.addingTimeInterval(200))

        let state = WorkoutActivity.state(of: workout)
        let next = try #require(state.next)
        #expect(next.exerciseID == "overhead-press")
        #expect(next.number == 3)
        #expect(state.finished == nil)

        for (index, set) in press.orderedSets.enumerated().dropFirst(2) {
            set.loadLb = 95
            set.reps = 5
            log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(400 + Double(index)))
        }
        let after = WorkoutActivity.state(of: workout)
        #expect(after.next?.exerciseID == "barbell-row")
        #expect(after.finished == "Overhead Press done · top set 95 × 5")
    }
}

extension WorkoutActivityTests {
    @Test("the Lock Screen says which number a set misses, and offers its check only once it has them")
    func missingNumber() throws {
        let workout = log.start(name: "Push A")
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: nil, reps: 8)
        #expect(WorkoutActivity.state(of: workout).next?.missing == .number)
        #expect(!WorkoutActivity.state(of: workout).canLog)
        log.update(set, loadLb: 135, reps: 8)
        #expect(WorkoutActivity.state(of: workout).next?.missing == nil)
        #expect(WorkoutActivity.state(of: workout).canLog)
    }
}
