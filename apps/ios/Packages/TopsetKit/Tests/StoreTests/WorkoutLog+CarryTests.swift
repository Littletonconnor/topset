import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: a typed weight carries to the sets after it")
struct WorkoutLogCarryTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A bench press with a working set at each load.
    private func bench(_ loads: [Double?]) throws -> [WorkoutSet] {
        let lift = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        while lift.orderedSets.count < loads.count { log.addSet(to: lift) }
        while lift.orderedSets.count > loads.count, let last = lift.orderedSets.last { log.delete(last) }
        let sets = lift.orderedSets
        for (set, load) in zip(sets, loads) { log.update(set, loadLb: load, reps: 5) }
        return sets
    }

    private func type(_ loadLb: Double, on set: WorkoutSet) {
        let old = set.loadLb
        log.update(set, loadLb: loadLb, reps: set.reps)
        log.carry(loadLb, from: old, after: set)
    }

    @Test("sets planned at the same weight follow, and the ones before stay")
    func sameWeight() throws {
        let sets = try bench([210, 210, 210])
        type(215, on: sets[1])
        #expect(sets.map(\.loadLb) == [210, 215, 215])
    }

    @Test("sets with no weight yet take it")
    func noWeight() throws {
        let sets = try bench([nil, nil, nil])
        type(95, on: sets[0])
        #expect(sets.map(\.loadLb) == [95, 95, 95])
    }

    @Test("a back-off at its own weight, a logged set and a warm-up keep theirs")
    func othersStay() throws {
        let sets = try bench([210, 185, 210, 210])
        log.log(sets[2], via: .row, restSeconds: 0)
        let lift = try #require(sets[0].exercise)
        log.addSet(to: lift, warmup: true)
        let warmUp = try #require(lift.orderedSets.first)
        log.update(warmUp, loadLb: 210, reps: 3)
        type(215, on: sets[0])
        #expect(sets.map(\.loadLb) == [215, 185, 210, 215])
        type(100, on: warmUp)
        #expect(sets.map(\.loadLb) == [215, 185, 210, 215])
    }

    @Test("the same weight typed again moves nothing")
    func unchanged() throws {
        let sets = try bench([210, 185])
        type(210, on: sets[0])
        #expect(sets.map(\.loadLb) == [210, 185])
    }
}
