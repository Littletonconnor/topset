import Foundation
import Store
import SwiftData
import Testing

@testable import Logging

@MainActor
@Suite("What a picked rest holds for")
struct RestKeepsTests {
    @Test("the lift's sets, the superset's rounds, or only the pause after a warm-up")
    func title() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.addSet(to: bench, warmup: true)
        #expect(RestKeeps(after: bench.orderedSets.first, in: log) == .thisRest)
        #expect(RestKeeps(after: bench.orderedSets.last, in: log) == .sets)
        #expect(RestKeeps(after: nil, in: log) == .thisRest)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 90)
        #expect(RestKeeps(after: curl.orderedSets.first, in: log) == .rounds)
    }
}
