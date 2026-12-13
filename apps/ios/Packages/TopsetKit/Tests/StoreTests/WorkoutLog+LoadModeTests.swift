import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log · load mode")
struct WorkoutLogLoadModeTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("pull-ups log reps alone until weight is added, and back")
    func pullUps() throws {
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("pull-up")), to: workout, for: nil)
        #expect(entry.loadMode == .repsOnly)
        #expect(entry.canSwitchLoad)
        log.setAddsWeight(true, on: entry)
        #expect(entry.loadMode == .added)
        let sets = entry.orderedSets
        log.update(sets[0], loadLb: 25, reps: 8)
        log.log(sets[0], via: .row, restSeconds: 0)
        log.update(sets[1], loadLb: 25, reps: 8)
        log.setAddsWeight(false, on: entry)
        #expect(entry.loadMode == .repsOnly)
        #expect(sets[0].loadLb == 25)
        #expect(sets[1].loadLb == nil)
    }

    @Test("a barbell lift always logs its weight")
    func bench() throws {
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.setAddsWeight(false, on: entry)
        #expect(entry.loadMode == .weight)
        #expect(!entry.canSwitchLoad)
        #expect(entry.chosenLoadMode == nil)
    }
}
