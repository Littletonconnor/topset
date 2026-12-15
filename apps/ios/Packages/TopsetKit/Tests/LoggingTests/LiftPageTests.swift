import Foundation
import Store
import SwiftData
import Testing
import Training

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

    @Test("the ⓘ says whether Topset is still finding the weight, then why; no ⓘ with nothing to say")
    func why() {
        #expect(LiftPage.why(nil, reason: nil) == nil)
        #expect(LiftPage.why(.calibrated, reason: nil) == nil)
        #expect(LiftPage.why(.settling, reason: "Hit 10, 11, 10.") == ["Settling in", "Hit 10, 11, 10."])
        #expect(LiftPage.why(.finding, reason: nil) == ["Finding its weight"])
        #expect(LiftPage.why(.calibrated, reason: "Adding 5.") == ["Adding 5."])
        #expect(
            LiftPage.why(nil, reason: nil, onBlocks: true) == [
                "Set the bar on blocks or stacked plates so it starts at mid-shin."
            ])
    }
}
