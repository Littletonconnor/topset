import Foundation
import Store
import SwiftData
import Testing

@testable import Logging

@MainActor
@Suite("Lift page")
struct LiftPageTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("the line under the name says the warm-up, then which working set, then done")
    func whereLine() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        log.addSet(to: entry, warmup: true)
        let plan = LiftPage.planLine(entry)
        func line() -> String { LiftPage.placeLine(WorkoutProgress(workout).entries[0]) }

        #expect(line() == "Warm-up · \(plan)")
        let sets = entry.orderedSets
        log.log(sets[0], via: .row, restSeconds: 0)
        #expect(line() == "Set 1 of 3 · \(plan)")
        log.log(sets[1], via: .row, restSeconds: 0)
        #expect(line() == "Set 2 of 3 · \(plan)")
        for set in sets.dropFirst(2) { log.log(set, via: .row, restSeconds: 0) }
        #expect(line() == "Done · \(plan)")
    }
}
