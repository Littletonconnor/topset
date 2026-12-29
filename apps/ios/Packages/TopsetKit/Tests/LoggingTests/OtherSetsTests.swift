import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Other sets")
struct OtherSetsTests {
    @Test("warm-ups fold once all are logged, and not while one is open or in doubt")
    func folds() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.addSet(to: bench, warmup: true)
        let lone = bench.orderedSets
        log.log(lone[0], via: .row, restSeconds: 0)
        #expect(!OtherSetsFold.folds(lone, open: lone[1]))

        log.addSet(to: bench, warmup: true)
        let sets = bench.orderedSets
        let warmUps = sets.filter { $0.type == .warmup }
        #expect(!OtherSetsFold.folds(sets, open: nil))
        for set in warmUps where !set.isLogged { log.log(set, via: .row, restSeconds: 0) }
        #expect(OtherSetsFold.folds(sets, open: sets.last))
        #expect(!OtherSetsFold.folds(sets, open: warmUps[0]))
        warmUps[0].loadInDoubt = true
        #expect(!OtherSetsFold.folds(sets, open: sets.last))
    }
}
