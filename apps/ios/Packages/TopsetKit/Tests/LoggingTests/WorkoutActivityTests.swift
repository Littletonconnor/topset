import Activities
import Foundation
import Store
import SwiftData
import Testing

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
        #expect(state.next?.hasPrefix("Barbell Bench Press ") == true)
        #expect(state.nextExerciseID == "barbell-bench-press")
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
}
