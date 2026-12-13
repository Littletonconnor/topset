import Foundation
import Store
import SwiftData
import Testing

@testable import Home

@MainActor
@Suite("Today card")
struct TodayCardTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("mid-workout, the card names the next set to do, numbered among working sets")
    func nextSet() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        first.loadLb = 185
        first.reps = 5
        log.log(first, via: .row, restSeconds: 0)
        let second = entry.orderedSets[1]
        second.loadLb = 185
        second.reps = 5
        second.rpe = 7
        #expect(TodayCard.nextSet(in: workout) == "Next: \(entry.name) · set 2 · 185 × 5 @ 7")
    }

    @Test("with every set logged there is no next set")
    func allLogged() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        for set in entry.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        #expect(TodayCard.nextSet(in: workout) == nil)
    }
}
