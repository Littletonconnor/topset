import Store
import SwiftData
import Testing

@testable import Logging

@MainActor
@Suite("Superset card")
struct SupersetCardTests {
    @Test("the card follows the round, or the lift tapped, and typing wins over both")
    func openSet() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 90)
        let sets = SupersetOrder.sets(of: [press, curl])
        let first = curl.orderedSets[0]
        #expect(SupersetCard.openSet(sets, chosen: nil, typing: nil)?.id == press.orderedSets[0].id)
        #expect(SupersetCard.openSet(sets, chosen: curl.id, typing: nil)?.id == first.id)
        #expect(SupersetCard.openSet(sets, chosen: curl.id, typing: sets[2])?.id == sets[2].id)
        // A tapped lift with nothing left falls back to the round.
        for set in curl.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        #expect(SupersetCard.openSet(sets, chosen: curl.id, typing: nil)?.id == press.orderedSets[0].id)
    }
}
